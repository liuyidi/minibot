import MinibotClient
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ChatMessage: Identifiable, Equatable {
    let id: String
    var role: String
    var content: String
    var reasoning: String
    var attachments: [ChatAttachment]
    var isStreaming: Bool
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var draft = ""
    @Published var pendingAttachments: [ChatAttachment] = []
    @Published var isStreaming = false
    @Published var errorText: String?
    @Published var statusHint = ""
    @Published var isImportingAttachments = false

    let session: SessionSummary
    private weak var app: AppModel?
    private var chatId: String
    private var unsub: MinibotWsClient.Unsubscribe?
    private var streamingAssistantId: String?

    private let maxAttachments = ChatAttachmentLimits.maxCount
    private let maxFileBytes = ChatAttachmentLimits.maxFileBytes

    static let starterSuggestions = [
        "总结一下当前会话",
        "帮我写一段回复",
        "列出可执行的下一步",
    ]

    init(session: SessionSummary) {
        self.session = session
        self.chatId = SessionKey.bareId(session.key)
    }

    var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return (!text.isEmpty || !pendingAttachments.isEmpty) && !isStreaming && !isImportingAttachments
    }

    func bind(app: AppModel) {
        self.app = app
    }

    func start() async {
        guard let app, let client = app.client else {
            errorText = "Client not ready — check Settings / pull to refresh Sessions"
            return
        }
        if !app.bootstrapped {
            await app.ensureReady()
        }
        do {
            if let thread = try await client.sessions.getThread(session.key) {
                let base = client.baseUrl
                messages = thread.messages
                    .filter { $0.role == "user" || $0.role == "assistant" }
                    .map { row in
                        ChatMessage(
                            id: row.id,
                            role: row.role,
                            content: row.content,
                            reasoning: row.reasoning ?? "",
                            attachments: Self.mapThreadMedia(row.media, baseURL: base),
                            isStreaming: false
                        )
                    }
            }
        } catch {
            errorText = error.localizedDescription
        }

        let ws = client.ensureWs()
        if ws.status != .open {
            ws.connect()
        }
        unsub?()
        unsub = ws.onChat(chatId) { [weak self] event in
            Task { @MainActor in
                self?.handle(event)
            }
        }
        statusHint = "attached \(chatId)"
    }

    func stop() {
        unsub?()
        unsub = nil
    }

    func removePendingAttachment(id: String) {
        pendingAttachments.removeAll { $0.id == id }
    }

    func applySuggestion(_ text: String) {
        draft = text
    }

    func ingestPhotoItems(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        isImportingAttachments = true
        defer { isImportingAttachments = false }

        for item in items {
            guard pendingAttachments.count < maxAttachments else {
                errorText = "最多添加 \(maxAttachments) 个附件"
                break
            }
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else { continue }
                guard let image = UIImage(data: data) else {
                    errorText = "无法读取所选图片"
                    continue
                }
                guard let encoded = encodeImage(image, preferredName: "photo.jpg") else {
                    errorText = "图片过大或无法编码（单文件 ≤ 6MB）"
                    continue
                }
                pendingAttachments.append(encoded)
            } catch {
                errorText = error.localizedDescription
            }
        }
    }

    func ingestFileURLs(_ urls: [URL]) {
        for url in urls {
            guard pendingAttachments.count < maxAttachments else {
                errorText = "最多添加 \(maxAttachments) 个附件"
                break
            }
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                guard data.count <= maxFileBytes else {
                    errorText = "文件过大（单文件 ≤ 6MB）"
                    continue
                }
                let mediaType = mimeType(for: url) ?? "application/octet-stream"
                guard isAllowedUploadMIME(mediaType) else {
                    errorText = "不支持的文件类型：\(mediaType)"
                    continue
                }
                if mediaType.hasPrefix("image/"), let image = UIImage(data: data) {
                    if let encoded = encodeImage(image, preferredName: url.lastPathComponent) {
                        pendingAttachments.append(encoded)
                    } else {
                        errorText = "图片过大或无法编码（单文件 ≤ 6MB）"
                    }
                    continue
                }
                pendingAttachments.append(
                    .file(
                        filename: url.lastPathComponent,
                        mediaType: mediaType,
                        localData: data
                    )
                )
            } catch {
                errorText = error.localizedDescription
            }
        }
    }

    func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        let attachments = pendingAttachments
        guard canSend, let client = app?.client else { return }

        draft = ""
        pendingAttachments = []
        messages.append(
            ChatMessage(
                id: UUID().uuidString,
                role: "user",
                content: text,
                reasoning: "",
                attachments: attachments,
                isStreaming: false
            )
        )
        let assistantId = UUID().uuidString
        streamingAssistantId = assistantId
        messages.append(
            ChatMessage(
                id: assistantId,
                role: "assistant",
                content: "",
                reasoning: "",
                attachments: [],
                isStreaming: true
            )
        )
        isStreaming = true
        errorText = nil

        let media: [MinibotWsClient.OutboundMedia] = attachments.compactMap { item in
            guard let dataURL = item.dataURL else { return nil }
            return .init(dataURL: dataURL, name: item.filename)
        }
        client.ws.sendMessage(chatId, content: text, media: media.isEmpty ? nil : media)
    }

    func abort() {
        app?.client?.ws.abort(chatId)
        finishStream()
    }

    private static func mapThreadMedia(
        _ media: [ThreadMediaAttachment]?,
        baseURL: String
    ) -> [ChatAttachment] {
        guard let media, !media.isEmpty else { return [] }
        return media.map { item in
            let name = item.name
            let kind = (item.kind ?? "").lowercased()
            let mediaType: String = {
                switch kind {
                case "image": return "image/jpeg"
                case "video": return "video/mp4"
                case "file":
                    if let name, let type = UTType(filenameExtension: (name as NSString).pathExtension),
                       let mime = type.preferredMIMEType
                    {
                        return mime
                    }
                    return "application/octet-stream"
                default:
                    if kind.hasPrefix("image") { return "image/jpeg" }
                    return "application/octet-stream"
                }
            }()
            return .file(
                url: URLHelpers.resolveMediaURL(item.url, baseURL: baseURL),
                filename: name,
                mediaType: mediaType
            )
        }
    }

    private func encodeImage(_ image: UIImage, preferredName: String) -> ChatAttachment? {
        var quality: CGFloat = 0.85
        var jpeg: Data?
        while quality >= 0.45 {
            jpeg = image.jpegData(compressionQuality: quality)
            if let jpeg, jpeg.count <= maxFileBytes { break }
            quality -= 0.1
        }
        guard let jpeg, jpeg.count <= maxFileBytes else { return nil }
        let name = preferredName.lowercased().hasSuffix(".jpg") || preferredName.lowercased().hasSuffix(".jpeg")
            ? preferredName
            : (preferredName as NSString).deletingPathExtension + ".jpg"
        return .file(filename: name, mediaType: "image/jpeg", localData: jpeg)
    }

    private func mimeType(for url: URL) -> String? {
        if let type = UTType(filenameExtension: url.pathExtension),
           let mime = type.preferredMIMEType
        {
            return mime
        }
        return nil
    }

    private func isAllowedUploadMIME(_ mime: String) -> Bool {
        let allowed: Set<String> = [
            "image/png", "image/jpeg", "image/webp", "image/gif",
            "video/mp4", "video/webm", "video/quicktime",
            "application/json", "application/pdf", "application/toml",
            "application/vnd.openxmlformats-officedocument.presentationml.presentation",
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            "application/x-yaml", "application/xhtml+xml", "application/xml", "application/yaml",
            "text/csv", "text/html", "text/markdown", "text/plain", "text/xml", "text/yaml",
        ]
        return allowed.contains(mime)
    }

    private func handle(_ event: InboundEvent) {
        switch event {
        case let .delta(_, text, _):
            appendAssistant(text)
        case let .message(_, text, kind):
            if kind == "reasoning" { return }
            if !text.isEmpty { replaceOrAppendAssistant(text) }
        case let .reasoningDelta(_, text, _):
            appendReasoning(text)
        case .reasoningEnd, .streamEnd, .turnEnd:
            finishStream()
        case let .error(_, detail, reason):
            errorText = detail ?? reason ?? "stream error"
            finishStream()
        default:
            break
        }
    }

    private func appendAssistant(_ text: String) {
        guard let id = streamingAssistantId,
              let idx = messages.firstIndex(where: { $0.id == id })
        else { return }
        messages[idx].content += text
    }

    private func appendReasoning(_ text: String) {
        guard let id = streamingAssistantId,
              let idx = messages.firstIndex(where: { $0.id == id })
        else { return }
        messages[idx].reasoning += text
    }

    private func replaceOrAppendAssistant(_ text: String) {
        guard let id = streamingAssistantId,
              let idx = messages.firstIndex(where: { $0.id == id })
        else { return }
        if messages[idx].content.isEmpty {
            messages[idx].content = text
        }
    }

    private func finishStream() {
        isStreaming = false
        if let id = streamingAssistantId,
           let idx = messages.firstIndex(where: { $0.id == id })
        {
            messages[idx].isStreaming = false
        }
        streamingAssistantId = nil
    }
}

struct ChatView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @StateObject private var model: ChatViewModel
    @State private var photoPicks: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var showScrollToBottom = false

    init(session: SessionSummary) {
        _model = StateObject(wrappedValue: ChatViewModel(session: session))
    }

    var body: some View {
        AEConversation {
            VStack(spacing: 0) {
                conversation
                if let err = model.errorText {
                    Text(err)
                        .font(.system(size: 13))
                        .foregroundStyle(brand.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 6)
                }
                if model.messages.isEmpty {
                    AESuggestions {
                        ForEach(ChatViewModel.starterSuggestions, id: \.self) { tip in
                            AESuggestion(text: tip, action: model.applySuggestion)
                        }
                    }
                    .padding(.bottom, 8)
                }
                composer
            }
        }
        .navigationTitle(model.session.title.isEmpty ? "对话" : model.session.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .task {
            model.bind(app: app)
            await model.start()
        }
        .onDisappear { model.stop() }
        .onChange(of: photoPicks) { _, items in
            guard !items.isEmpty else { return }
            Task {
                await model.ingestPhotoItems(items)
                photoPicks = []
            }
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: Self.allowedFileTypes,
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case let .success(urls):
                model.ingestFileURLs(urls)
            case let .failure(error):
                model.errorText = error.localizedDescription
            }
        }
    }

    private static let allowedFileTypes: [UTType] = [
        .image, .jpeg, .png, .gif,
        .pdf, .plainText, .utf8PlainText, .json, .commaSeparatedText,
        .html, .xml, .sourceCode,
        .mpeg4Movie, .movie, .quickTimeMovie,
        UTType(filenameExtension: "webp"),
        UTType(filenameExtension: "md"),
        UTType(filenameExtension: "yaml"),
        UTType(filenameExtension: "yml"),
        UTType(filenameExtension: "toml"),
        UTType(filenameExtension: "docx"),
        UTType(filenameExtension: "xlsx"),
        UTType(filenameExtension: "pptx"),
    ].compactMap { $0 }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    AEConversationContent {
                        if model.messages.isEmpty {
                            AEConversationEmptyState(
                                title: "开始对话",
                                subtitle: "输入消息，或点下方建议快速开始。",
                                systemImage: "bubble.left.and.bubble.right"
                            )
                            .id("empty")
                        } else {
                            ForEach(model.messages) { msg in
                                ChatMessageRow(message: msg)
                                    .id(msg.id)
                            }
                        }
                    }
                }
                .onChange(of: model.messages) { _, new in
                    if let last = new.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        showScrollToBottom = false
                    }
                }

                if showScrollToBottom {
                    AEConversationScrollButton {
                        if let last = model.messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                        showScrollToBottom = false
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 12)
                }
            }
        }
    }

    private var composer: some View {
        AEPromptInput {
            AEPromptInputHeader {
                if !model.pendingAttachments.isEmpty {
                    Attachments(variant: .inline) {
                        ForEach(model.pendingAttachments) { item in
                            AttachmentChip(
                                data: item,
                                onRemove: { model.removePendingAttachment(id: item.id) }
                            )
                        }
                    }
                }
            }

            AEPromptInputBody {
                AEPromptInputTextarea(
                    text: $model.draft,
                    placeholder: "输入消息"
                )
            }

            AEPromptInputFooter {
                AEPromptInputTools {
                    PhotosPicker(
                        selection: $photoPicks,
                        maxSelectionCount: max(
                            1,
                            ChatAttachmentLimits.maxCount - model.pendingAttachments.count
                        ),
                        matching: .images
                    ) {
                        attachToolLabel(systemName: "photo", busy: model.isImportingAttachments)
                    }
                    .disabled(attachDisabled)
                    .accessibilityLabel("添加图片")

                    AEPromptInputButton(systemImage: "paperclip", label: "添加文件") {
                        showFileImporter = true
                    }
                    .disabled(attachDisabled)
                }

                Spacer(minLength: 0)

                AEPromptInputSubmit(
                    enabled: model.canSend,
                    isStreaming: model.isStreaming,
                    onSubmit: { Task { await model.send() } },
                    onStop: model.abort
                )
            }
        }
    }

    private var attachDisabled: Bool {
        model.isStreaming
            || model.isImportingAttachments
            || model.pendingAttachments.count >= ChatAttachmentLimits.maxCount
    }

    private func attachToolLabel(systemName: String, busy: Bool) -> some View {
        Group {
            if busy {
                ProgressView()
                    .tint(brand.gray)
                    .scaleEffect(0.85)
            } else {
                Image(systemName: systemName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(brand.textSecondary)
            }
        }
        .frame(width: 34, height: 34)
        .background(brand.lightGray)
        .clipShape(Circle())
    }
}

struct ChatMessageRow: View {
    @Environment(\.brand) private var brand
    let message: ChatMessage
    @State private var reasoningOpen = true

    private var role: AEMessageRole {
        message.role == "user" ? .user : .assistant
    }

    var body: some View {
        AEMessage(from: role) {
            if !message.reasoning.isEmpty {
                AEReasoning(
                    isOpen: $reasoningOpen,
                    isStreaming: message.isStreaming && message.content.isEmpty
                ) {
                    AEReasoningTrigger(
                        isOpen: $reasoningOpen,
                        title: "思考过程",
                        isStreaming: message.isStreaming && message.content.isEmpty
                    )
                    AEReasoningContent(text: message.reasoning, isOpen: reasoningOpen)
                }
            }

            if !message.attachments.isEmpty {
                Attachments(variant: .grid) {
                    ForEach(message.attachments) { item in
                        AttachmentGridItem(data: item)
                    }
                }
            }

            if !(message.content.isEmpty && !message.isStreaming && message.attachments.isEmpty) {
                AEMessageContent(role: role) {
                    AEMessageResponse(text: message.content, isStreaming: message.isStreaming)
                }
            }

            if role == .assistant, !message.content.isEmpty, !message.isStreaming {
                AEMessageActions {
                    AEMessageAction(systemImage: "doc.on.doc", label: "复制") {
                        UIPasteboard.general.string = message.content
                    }
                }
            }
        }
    }
}
