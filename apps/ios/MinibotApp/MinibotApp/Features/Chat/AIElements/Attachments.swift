import SwiftUI
import UIKit

// MARK: - Types (aligned with AI Elements `attachments`)

enum AttachmentMediaCategory: String, Equatable {
    case image
    case video
    case audio
    case document
    case source
    case unknown
}

enum AttachmentVariant: String, Equatable {
    case grid
    case inline
    case list
}

enum ChatAttachmentKind: String, Equatable {
    case file
    case sourceDocument
}

/// Local model mirroring AI SDK `FileUIPart` / `SourceDocumentUIPart` (+ `id`).
struct ChatAttachment: Identifiable, Equatable {
    let id: String
    var kind: ChatAttachmentKind
    var url: URL?
    var filename: String?
    var title: String?
    var mediaType: String?
    /// Local bytes for preview / wire encoding before upload.
    var localData: Data?

    /// Prefer image bytes for SwiftUI preview helpers.
    var localImageData: Data? {
        guard let mediaType, mediaType.hasPrefix("image/") else { return localData }
        return localData
    }

    /// WS `media[].data_url` payload (data URL).
    var dataURL: String? {
        guard let localData, let mediaType, !mediaType.isEmpty else { return nil }
        return "data:\(mediaType);base64,\(localData.base64EncodedString())"
    }

    static func file(
        id: String = UUID().uuidString,
        url: URL? = nil,
        filename: String? = nil,
        mediaType: String? = nil,
        localData: Data? = nil
    ) -> ChatAttachment {
        ChatAttachment(
            id: id,
            kind: .file,
            url: url,
            filename: filename,
            title: nil,
            mediaType: mediaType,
            localData: localData
        )
    }

    static func sourceDocument(
        id: String = UUID().uuidString,
        title: String? = nil,
        filename: String? = nil,
        mediaType: String? = nil,
        url: URL? = nil
    ) -> ChatAttachment {
        ChatAttachment(
            id: id,
            kind: .sourceDocument,
            url: url,
            filename: filename,
            title: title,
            mediaType: mediaType,
            localData: nil
        )
    }
}

enum ChatAttachmentLimits {
    static let maxCount = 4
    static let maxFileBytes = 6 * 1024 * 1024
}

func getMediaCategory(_ data: ChatAttachment) -> AttachmentMediaCategory {
    if data.kind == .sourceDocument { return .source }
    let mediaType = data.mediaType ?? ""
    if mediaType.hasPrefix("image/") { return .image }
    if mediaType.hasPrefix("video/") { return .video }
    if mediaType.hasPrefix("audio/") { return .audio }
    if mediaType.hasPrefix("application/") || mediaType.hasPrefix("text/") { return .document }
    return .unknown
}

func getAttachmentLabel(_ data: ChatAttachment) -> String {
    if data.kind == .sourceDocument {
        return data.title ?? data.filename ?? "Source"
    }
    let category = getMediaCategory(data)
    return data.filename ?? (category == .image ? "Image" : "Attachment")
}

func attachmentSystemImage(for category: AttachmentMediaCategory) -> String {
    switch category {
    case .image: return "photo"
    case .video: return "video"
    case .audio: return "music.note"
    case .document: return "doc.text"
    case .source: return "globe"
    case .unknown: return "paperclip"
    }
}

// MARK: - Environment

private struct AttachmentsVariantKey: EnvironmentKey {
    static let defaultValue: AttachmentVariant = .grid
}

private struct AttachmentItemKey: EnvironmentKey {
    static let defaultValue: AttachmentItemContext? = nil
}

struct AttachmentItemContext: Equatable {
    var data: ChatAttachment
    var mediaCategory: AttachmentMediaCategory
    var onRemove: (() -> Void)?

    static func == (lhs: AttachmentItemContext, rhs: AttachmentItemContext) -> Bool {
        lhs.data == rhs.data
            && lhs.mediaCategory == rhs.mediaCategory
            && (lhs.onRemove == nil) == (rhs.onRemove == nil)
    }
}

private extension EnvironmentValues {
    var attachmentsVariant: AttachmentVariant {
        get { self[AttachmentsVariantKey.self] }
        set { self[AttachmentsVariantKey.self] = newValue }
    }

    var attachmentItem: AttachmentItemContext? {
        get { self[AttachmentItemKey.self] }
        set { self[AttachmentItemKey.self] = newValue }
    }
}

// MARK: - Attachments (container)

struct Attachments<Content: View>: View {
    var variant: AttachmentVariant = .grid
    @ViewBuilder var content: () -> Content

    var body: some View {
        Group {
            switch variant {
            case .list:
                VStack(alignment: .leading, spacing: 8) {
                    content()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .grid, .inline:
                FlowLayout(spacing: 8) {
                    content()
                }
            }
        }
        .environment(\.attachmentsVariant, variant)
    }
}

// MARK: - Attachment (item)

struct Attachment<Content: View>: View {
    @Environment(\.brand) private var brand
    @Environment(\.attachmentsVariant) private var variant

    let data: ChatAttachment
    var onRemove: (() -> Void)?
    @ViewBuilder var content: () -> Content

    private var mediaCategory: AttachmentMediaCategory { getMediaCategory(data) }

    var body: some View {
        Group {
            switch variant {
            case .grid:
                ZStack(alignment: .topTrailing) {
                    content()
                }
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            case .inline:
                HStack(spacing: 6) {
                    content()
                }
                .padding(.horizontal, 6)
                .frame(height: 32)
                .background(brand.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(brand.border, lineWidth: 0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            case .list:
                HStack(spacing: 12) {
                    content()
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(brand.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(brand.border, lineWidth: 0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .environment(
            \.attachmentItem,
            AttachmentItemContext(data: data, mediaCategory: mediaCategory, onRemove: onRemove)
        )
    }
}

// MARK: - AttachmentPreview

struct AttachmentPreview: View {
    @Environment(\.brand) private var brand
    @Environment(\.attachmentsVariant) private var variant
    @Environment(\.attachmentItem) private var item

    var fallbackSystemImage: String?

    var body: some View {
        let category = item?.mediaCategory ?? .unknown
        let data = item?.data

        Group {
            if let data, category == .image, let image = resolvedImage(data) {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: fallbackSystemImage ?? attachmentSystemImage(for: category))
                    .font(.system(size: iconPointSize, weight: .medium))
                    .foregroundStyle(brand.muted)
            }
        }
        .frame(width: previewSize, height: previewSize)
        .frame(maxWidth: variant == .grid ? .infinity : nil, maxHeight: variant == .grid ? .infinity : nil)
        .background(previewBackground)
        .clipShape(RoundedRectangle(cornerRadius: previewCorner, style: .continuous))
        .clipped()
    }

    private var previewSize: CGFloat {
        switch variant {
        case .grid: return 96
        case .inline: return 20
        case .list: return 48
        }
    }

    private var previewCorner: CGFloat {
        switch variant {
        case .grid: return 0
        case .inline, .list: return 4
        }
    }

    private var iconPointSize: CGFloat {
        variant == .inline ? 10 : 14
    }

    private var previewBackground: Color {
        switch variant {
        case .inline: return brand.background
        case .grid, .list: return brand.lightGray
        }
    }

    private func resolvedImage(_ data: ChatAttachment) -> Image? {
        if let bytes = data.localImageData, let ui = UIImage(data: bytes) {
            return Image(uiImage: ui)
        }
        // Remote URLs need AsyncImage at call site; keep icon fallback for nil local.
        return nil
    }
}

/// Grid/list image preview that loads remote `url` when local data is absent.
struct AttachmentRemotePreview: View {
    @Environment(\.brand) private var brand
    @Environment(\.attachmentsVariant) private var variant
    @Environment(\.attachmentItem) private var item

    var body: some View {
        let category = item?.mediaCategory ?? .unknown
        let data = item?.data

        Group {
            if let data, category == .image {
                if let bytes = data.localImageData, let ui = UIImage(data: bytes) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                } else if let url = data.url {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case let .success(image):
                            image.resizable().scaledToFill()
                        case .failure:
                            iconView(for: category)
                        case .empty:
                            ProgressView().scaleEffect(0.7)
                        @unknown default:
                            iconView(for: category)
                        }
                    }
                } else {
                    iconView(for: category)
                }
            } else {
                iconView(for: category)
            }
        }
        .frame(width: size, height: size)
        .frame(maxWidth: variant == .grid ? .infinity : nil, maxHeight: variant == .grid ? .infinity : nil)
        .background(variant == .inline ? brand.background : brand.lightGray)
        .clipShape(RoundedRectangle(cornerRadius: variant == .grid ? 0 : 4, style: .continuous))
        .clipped()
    }

    private var size: CGFloat {
        switch variant {
        case .grid: return 96
        case .inline: return 20
        case .list: return 48
        }
    }

    private func iconView(for category: AttachmentMediaCategory) -> some View {
        Image(systemName: attachmentSystemImage(for: category))
            .font(.system(size: variant == .inline ? 10 : 14, weight: .medium))
            .foregroundStyle(brand.muted)
    }
}

// MARK: - AttachmentInfo

struct AttachmentInfo: View {
    @Environment(\.brand) private var brand
    @Environment(\.attachmentsVariant) private var variant
    @Environment(\.attachmentItem) private var item

    var showMediaType: Bool = false

    var body: some View {
        if variant == .grid {
            EmptyView()
        } else if let item {
            VStack(alignment: .leading, spacing: 2) {
                Text(getAttachmentLabel(item.data))
                    .font(.system(size: variant == .inline ? 13 : 15, weight: .medium))
                    .foregroundStyle(brand.text)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if showMediaType, let mediaType = item.data.mediaType, !mediaType.isEmpty {
                    Text(mediaType)
                        .font(.system(size: 12))
                        .foregroundStyle(brand.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            .frame(maxWidth: variant == .list ? .infinity : 120, alignment: .leading)
        }
    }
}

// MARK: - AttachmentRemove

struct AttachmentRemove: View {
    @Environment(\.brand) private var brand
    @Environment(\.attachmentsVariant) private var variant
    @Environment(\.attachmentItem) private var item

    var label: String = "Remove"

    var body: some View {
        if let onRemove = item?.onRemove {
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(brand.textSecondary)
                    .frame(width: hitSize, height: hitSize)
                    .background(removeBackground)
                    .clipShape(RoundedRectangle(cornerRadius: variant == .grid ? hitSize / 2 : 4, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .padding(variant == .grid ? 8 : 0)
        }
    }

    private var iconSize: CGFloat {
        switch variant {
        case .grid: return 10
        case .inline: return 9
        case .list: return 14
        }
    }

    private var hitSize: CGFloat {
        switch variant {
        case .grid: return 24
        case .inline: return 20
        case .list: return 32
        }
    }

    private var removeBackground: Color {
        switch variant {
        case .grid: return brand.card.opacity(0.85)
        case .inline, .list: return .clear
        }
    }
}

// MARK: - AttachmentEmpty

struct AttachmentEmpty: View {
    @Environment(\.brand) private var brand
    var message: String = "No attachments"

    var body: some View {
        Text(message)
            .font(.system(size: 14))
            .foregroundStyle(brand.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(16)
    }
}

// MARK: - Convenience: composed chips

/// Ready-to-use attachment chip matching AI Elements usage examples.
struct AttachmentChip: View {
    let data: ChatAttachment
    var variant: AttachmentVariant = .inline
    var showMediaType: Bool = false
    var onRemove: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        Attachment(data: data, onRemove: onRemove) {
            AttachmentRemotePreview()
            AttachmentInfo(showMediaType: showMediaType)
            AttachmentRemove()
        }
        .environment(\.attachmentsVariant, variant)
        .onTapGesture { onTap?() }
        .contextMenu {
            if let onRemove {
                Button(role: .destructive, action: onRemove) {
                    Label("Remove", systemImage: "trash")
                }
            }
            if data.url != nil || data.localImageData != nil {
                Button {
                    onTap?()
                } label: {
                    Label("Preview", systemImage: "eye")
                }
            }
        }
    }
}

struct AttachmentGridItem: View {
    let data: ChatAttachment
    var onRemove: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        Attachment(data: data, onRemove: onRemove) {
            AttachmentRemotePreview()
            AttachmentRemove()
        }
        .environment(\.attachmentsVariant, .grid)
        .onTapGesture { onTap?() }
        .contextMenu {
            if let onRemove {
                Button(role: .destructive, action: onRemove) {
                    Label("Remove", systemImage: "trash")
                }
            }
        }
    }
}

struct AttachmentListRow: View {
    let data: ChatAttachment
    var showMediaType: Bool = true
    var onRemove: (() -> Void)?
    var onTap: (() -> Void)?

    var body: some View {
        Attachment(data: data, onRemove: onRemove) {
            AttachmentRemotePreview()
            AttachmentInfo(showMediaType: showMediaType)
            Spacer(minLength: 0)
            AttachmentRemove()
        }
        .environment(\.attachmentsVariant, .list)
        .onTapGesture { onTap?() }
    }
}

// MARK: - Simple flow layout (wrap)

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var height: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            height = max(height, y + rowHeight)
        }
        return CGSize(width: maxWidth.isFinite ? maxWidth : x, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: x, y: y),
                proposal: ProposedViewSize(width: size.width, height: size.height)
            )
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
    }
}

#if DEBUG
#Preview("Attachments variants") {
    let samples: [ChatAttachment] = [
        .file(filename: "photo.jpg", mediaType: "image/jpeg"),
        .file(filename: "notes.pdf", mediaType: "application/pdf"),
        .file(filename: "clip.mp4", mediaType: "video/mp4"),
        .sourceDocument(title: "docs.ai-sdk.dev", filename: "page.html", mediaType: "text/html"),
    ]

    ScrollView {
        VStack(alignment: .leading, spacing: 24) {
            Text("Grid").font(.headline)
            Attachments(variant: .grid) {
                ForEach(samples) { item in
                    AttachmentGridItem(data: item, onRemove: {})
                }
            }

            Text("Inline").font(.headline)
            Attachments(variant: .inline) {
                ForEach(samples) { item in
                    AttachmentChip(data: item, onRemove: {})
                }
            }

            Text("List").font(.headline)
            Attachments(variant: .list) {
                ForEach(samples) { item in
                    AttachmentListRow(data: item, onRemove: {})
                }
            }

            AttachmentEmpty()
        }
        .padding()
    }
    .environment(\.brand, .light)
}
#endif
