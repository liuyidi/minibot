import MinibotClient
import SwiftUI

struct ChatMessage: Identifiable, Equatable {
    let id: String
    var role: String
    var content: String
    var reasoning: String
    var isStreaming: Bool
}

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var draft = ""
    @Published var isStreaming = false
    @Published var errorText: String?
    @Published var statusHint = ""

    let session: SessionSummary
    private weak var app: AppModel?
    private var chatId: String
    private var unsub: MinibotWsClient.Unsubscribe?
    private var streamingAssistantId: String?

    init(session: SessionSummary) {
        self.session = session
        self.chatId = SessionKey.bareId(session.key)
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
                messages = thread.messages
                    .filter { $0.role == "user" || $0.role == "assistant" }
                    .map {
                        ChatMessage(
                            id: $0.id,
                            role: $0.role,
                            content: $0.content,
                            reasoning: $0.reasoning ?? "",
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

    func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let client = app?.client else { return }
        draft = ""
        messages.append(
            ChatMessage(id: UUID().uuidString, role: "user", content: text, reasoning: "", isStreaming: false)
        )
        let assistantId = UUID().uuidString
        streamingAssistantId = assistantId
        messages.append(
            ChatMessage(id: assistantId, role: "assistant", content: "", reasoning: "", isStreaming: true)
        )
        isStreaming = true
        errorText = nil
        client.ws.sendMessage(chatId, content: text)
    }

    func abort() {
        app?.client?.ws.abort(chatId)
        finishStream()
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

    init(session: SessionSummary) {
        _model = StateObject(wrappedValue: ChatViewModel(session: session))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(model.messages) { msg in
                            MessageBubble(message: msg)
                                .id(msg.id)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .onChange(of: model.messages) { _, new in
                    if let last = new.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            if let err = model.errorText {
                Text(err)
                    .font(.system(size: 13))
                    .foregroundStyle(brand.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }

            composer
        }
        .background(brand.background)
        .navigationTitle(model.session.title.isEmpty ? "对话" : model.session.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .task {
            model.bind(app: app)
            await model.start()
        }
        .onDisappear { model.stop() }
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("输入消息", text: $model.draft, axis: .vertical)
                .font(.system(size: 16))
                .foregroundStyle(brand.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(brand.card)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(brand.composerBorder, lineWidth: 0.5)
                )
                .lineLimit(1 ... 6)

            if model.isStreaming {
                Button("停止", action: model.abort)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(brand.red)
                    .padding(.bottom, 8)
            } else {
                Button {
                    Task { await model.send() }
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(brand.onPrimary)
                        .frame(width: 36, height: 36)
                        .background(brand.primary)
                        .clipShape(Circle())
                }
                .disabled(model.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(model.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.35 : 1)
                .padding(.bottom, 2)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(brand.card)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(brand.composerBorder)
                .frame(height: 0.5)
        }
    }
}

struct MessageBubble: View {
    @Environment(\.brand) private var brand
    let message: ChatMessage

    private var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack {
            if isUser { Spacer(minLength: 48) }
            VStack(alignment: .leading, spacing: 8) {
                if !message.reasoning.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        DisclosureGroup("思考过程") {
                            Text(message.reasoning)
                                .font(.system(size: 13))
                                .foregroundStyle(brand.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(brand.text)
                    }
                    .padding(12)
                    .background(brand.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(brand.border, lineWidth: 0.5)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Group {
                    if message.content.isEmpty && message.isStreaming {
                        Text("回复中…")
                            .font(.system(size: 16))
                            .foregroundStyle(brand.textSecondary)
                    } else {
                        Text(attributedContent)
                            .font(.system(size: 16))
                            .foregroundStyle(isUser ? brand.userBubbleText : brand.text)
                            .textSelection(.enabled)
                    }
                }
                .padding(.horizontal, isUser ? 14 : 0)
                .padding(.vertical, isUser ? 10 : 0)
                .background(isUser ? brand.userBubble : brand.assistantBubble)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                if message.isStreaming {
                    ProgressView()
                        .tint(brand.gray)
                        .scaleEffect(0.8)
                }
            }
            if !isUser { Spacer(minLength: 8) }
        }
    }

    private var attributedContent: AttributedString {
        (try? AttributedString(
            markdown: message.content,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(message.content)
    }
}
