import MarkdownUI
import SwiftUI

// MARK: - Message (AI Elements)

enum AEMessageRole: String {
    case user
    case assistant
    case system
}

struct AEMessage<Content: View>: View {
    var from: AEMessageRole
    @ViewBuilder var content: () -> Content

    private var isUser: Bool { from == .user }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if isUser { Spacer(minLength: 48) }
            VStack(alignment: isUser ? .trailing : .leading, spacing: 8) {
                content()
            }
            .frame(maxWidth: isUser ? 320 : .infinity, alignment: isUser ? .trailing : .leading)
            if !isUser { Spacer(minLength: 8) }
        }
    }
}

struct AEMessageContent<Content: View>: View {
    @Environment(\.brand) private var brand
    var role: AEMessageRole = .assistant
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, role == .user ? 14 : 0)
            .padding(.vertical, role == .user ? 10 : 0)
            // Use a shaped background instead of clipShape — clipping was
            // cutting off MarkdownUI glyphs / list markers at the corners
            // (especially assistant messages with zero padding).
            .background {
                if role == .user {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(brand.userBubble)
                }
            }
            .foregroundStyle(role == .user ? brand.userBubbleText : brand.text)
    }
}

struct AEMessageResponse: View {
    @Environment(\.brand) private var brand
    var text: String
    var isStreaming: Bool = false

    var body: some View {
        Group {
            if text.isEmpty && isStreaming {
                AEShimmer(text: "回复中…")
            } else if !text.isEmpty {
                Markdown(text)
                    .markdownTheme(Self.chatTheme(brand: brand))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// GFM-capable theme aligned with Minibot brand (via MarkdownUI).
    private static func chatTheme(brand: BrandPalette) -> Theme {
        Theme.gitHub
            .text {
                ForegroundColor(brand.text)
                FontSize(16)
            }
            .strong {
                FontWeight(.semibold)
            }
            .code {
                FontFamilyVariant(.monospaced)
                FontSize(.em(0.88))
                BackgroundColor(brand.lightGray)
            }
            .link {
                ForegroundColor(brand.primary)
            }
            .codeBlock { configuration in
                ScrollView(.horizontal, showsIndicators: false) {
                    configuration.label
                        .relativeLineSpacing(.em(0.2))
                        .markdownTextStyle {
                            FontFamilyVariant(.monospaced)
                            FontSize(.em(0.85))
                            ForegroundColor(brand.text)
                        }
                        .padding(12)
                }
                .background(brand.lightGray)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .markdownMargin(top: 8, bottom: 8)
            }
            .blockquote { configuration in
                HStack(alignment: .top, spacing: 0) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(brand.border)
                        .frame(width: 3)
                    configuration.label
                        .markdownTextStyle {
                            ForegroundColor(brand.textSecondary)
                        }
                        .padding(.leading, 10)
                }
                .markdownMargin(top: 4, bottom: 4)
            }
    }
}

struct AEMessageActions<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 4) { content() }
            .padding(.top, 2)
    }
}

struct AEMessageAction: View {
    @Environment(\.brand) private var brand
    var systemImage: String
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(brand.textSecondary)
                .frame(width: 28, height: 28)
                .background(brand.lightGray)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct AEMessageToolbar<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 8) { content() }
    }
}

/// Branch navigator for alternate assistant replies.
struct AEMessageBranch: View {
    @Environment(\.brand) private var brand
    @Binding var index: Int
    var count: Int

    var body: some View {
        HStack(spacing: 8) {
            Button {
                index = max(0, index - 1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 12, weight: .semibold))
            }
            .disabled(index <= 0)

            Text("\(index + 1)/\(max(count, 1))")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(brand.textSecondary)
                .monospacedDigit()

            Button {
                index = min(count - 1, index + 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
            }
            .disabled(index >= count - 1)
        }
        .foregroundStyle(brand.textSecondary)
        .buttonStyle(.plain)
    }
}
