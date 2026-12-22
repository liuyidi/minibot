import SwiftUI

// MARK: - Reasoning

struct AEReasoning<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var isStreaming: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onChange(of: isStreaming) { _, streaming in
            if streaming { isOpen = true }
        }
    }
}

struct AEReasoningTrigger: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var title: String = "Thinking"
    var isStreaming: Bool = false

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isOpen.toggle() }
        } label: {
            HStack(spacing: 8) {
                if isStreaming {
                    AEShimmer(text: title)
                } else {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(brand.text)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(brand.muted)
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
        }
        .buttonStyle(.plain)
    }
}

struct AEReasoningContent: View {
    @Environment(\.brand) private var brand
    var text: String
    var isOpen: Bool

    var body: some View {
        if isOpen {
            Text(text.isEmpty ? "…" : text)
                .font(.system(size: 13))
                .foregroundStyle(brand.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
                .transition(.opacity.combined(with: .move(edge: .top)))
        }
    }
}

// MARK: - Chain of Thought

enum AEChainStepStatus: String {
    case complete
    case active
    case pending
}

struct AEChainOfThought<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct AEChainOfThoughtHeader: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var title: String = "Chain of Thought"

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isOpen.toggle() }
        } label: {
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 13, weight: .medium))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
            .foregroundStyle(brand.text)
        }
        .buttonStyle(.plain)
    }
}

struct AEChainOfThoughtContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(alignment: .leading, spacing: 10) { content() }
                .transition(.opacity)
        }
    }
}

struct AEChainOfThoughtStep: View {
    @Environment(\.brand) private var brand
    var label: String
    var description: String? = nil
    var status: AEChainStepStatus = .complete
    var systemImage: String = "circle.fill"

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: iconName)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(iconColor)
                .frame(width: 16, height: 16)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(status == .pending ? brand.muted : brand.text)
                if let description, !description.isEmpty {
                    Text(description)
                        .font(.system(size: 12))
                        .foregroundStyle(brand.textSecondary)
                }
            }
        }
    }

    private var iconName: String {
        switch status {
        case .complete: return "checkmark.circle.fill"
        case .active: return "circle.dotted"
        case .pending: return "circle"
        }
    }

    private var iconColor: Color {
        switch status {
        case .complete: return brand.green
        case .active: return brand.primary
        case .pending: return brand.muted
        }
    }
}

struct AEChainOfThoughtSearchResults<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        FlowHStack(spacing: 6) { content() }
            .padding(.leading, 26)
    }
}

struct AEChainOfThoughtSearchResult: View {
    @Environment(\.brand) private var brand
    var title: String

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(brand.textSecondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(brand.lightGray)
            .clipShape(Capsule())
    }
}

struct AEChainOfThoughtImage: View {
    var image: Image
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            image
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 160)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            if let caption {
                Text(caption)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.leading, 26)
    }
}

/// Simple wrapping HStack for badges.
private struct FlowHStack<Content: View>: View {
    var spacing: CGFloat = 6
    @ViewBuilder var content: () -> Content

    var body: some View {
        // Compact wrap substitute: horizontal scroll keeps layout simple on iOS.
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) { content() }
        }
    }
}
