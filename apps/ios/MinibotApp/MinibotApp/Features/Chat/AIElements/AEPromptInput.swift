import SwiftUI

// MARK: - Prompt Input

struct AEPromptInput<Content: View>: View {
    @Environment(\.brand) private var brand
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(brand.card)
        .overlay(alignment: .top) {
            Rectangle().fill(brand.composerBorder).frame(height: 0.5)
        }
    }
}

struct AEPromptInputBody<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { content() }
}

struct AEPromptInputHeader<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { content() }
}

struct AEPromptInputTextarea: View {
    @Environment(\.brand) private var brand
    @Binding var text: String
    var placeholder: String = "Message…"
    var minLines: Int = 1
    var maxLines: Int = 6

    var body: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .font(.system(size: 16))
            .foregroundStyle(brand.text)
            .lineLimit(minLines ... maxLines)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(brand.background)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(brand.composerBorder, lineWidth: 0.5)
            )
    }
}

struct AEPromptInputFooter<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            content()
        }
    }
}

struct AEPromptInputTools<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 6) { content() }
    }
}

struct AEPromptInputButton: View {
    @Environment(\.brand) private var brand
    var systemImage: String
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(brand.textSecondary)
                .frame(width: 34, height: 34)
                .background(brand.lightGray)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct AEPromptInputSubmit: View {
    @Environment(\.brand) private var brand
    var enabled: Bool = true
    var isStreaming: Bool = false
    var stopTitle: String = "停止"
    var onSubmit: () -> Void
    var onStop: (() -> Void)?

    var body: some View {
        if isStreaming, let onStop {
            Button(stopTitle, action: onStop)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(brand.red)
        } else {
            Button(action: onSubmit) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(brand.onPrimary)
                    .frame(width: 36, height: 36)
                    .background(brand.primary)
                    .clipShape(Circle())
            }
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.35)
            .buttonStyle(.plain)
            .accessibilityLabel("发送")
        }
    }
}

// MARK: - Suggestions

struct AESuggestions<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { content() }
                .padding(.horizontal, 16)
        }
    }
}

struct AESuggestion: View {
    @Environment(\.brand) private var brand
    var text: String
    var action: (String) -> Void

    var body: some View {
        Button {
            action(text)
        } label: {
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(brand.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(brand.card)
                .overlay(
                    Capsule().stroke(brand.border, lineWidth: 0.5)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Question

struct AEQuestion<Content: View>: View {
    @Environment(\.brand) private var brand
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct AEQuestionPrompt: View {
    @Environment(\.brand) private var brand
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(brand.text)
    }
}

struct AEQuestionDescription: View {
    @Environment(\.brand) private var brand
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(brand.textSecondary)
    }
}

struct AEQuestionOptions<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 8) { content() }
    }
}

struct AEQuestionOption: View {
    @Environment(\.brand) private var brand
    var title: String
    var selected: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.system(size: 15))
                    .foregroundStyle(brand.text)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? brand.primary : brand.muted)
            }
            .padding(12)
            .background(selected ? brand.lightGray : brand.background)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(brand.border, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

struct AEQuestionActions<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack { Spacer(); content() }
    }
}

struct AEQuestionSubmit: View {
    @Environment(\.brand) private var brand
    var title: String = "Submit"
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(brand.onPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(brand.primary)
            .clipShape(Capsule())
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.4)
    }
}
