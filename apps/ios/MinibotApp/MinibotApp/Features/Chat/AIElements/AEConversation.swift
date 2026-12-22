import SwiftUI

// MARK: - Conversation

struct AEConversation<Content: View>: View {
    @Environment(\.brand) private var brand
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(brand.background)
    }
}

struct AEConversationContent<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var spacing: CGFloat = 12

    var body: some View {
        LazyVStack(alignment: .leading, spacing: spacing) {
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct AEConversationEmptyState: View {
    @Environment(\.brand) private var brand
    var title: String = "Start a conversation"
    var subtitle: String = "Send a message to begin."
    var systemImage: String = "bubble.left.and.bubble.right"

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(brand.muted)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(brand.text)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(brand.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }
}

struct AEConversationScrollButton: View {
    @Environment(\.brand) private var brand
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.down")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(brand.text)
                .frame(width: 36, height: 36)
                .background(brand.card)
                .clipShape(Circle())
                .overlay(Circle().stroke(brand.border, lineWidth: 0.5))
                .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Scroll to bottom")
    }
}

// MARK: - Checkpoint

struct AECheckpoint<Content: View>: View {
    @Environment(\.brand) private var brand
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 8) {
            content()
            Rectangle()
                .fill(brand.border)
                .frame(height: 0.5)
        }
        .padding(.vertical, 8)
    }
}

struct AECheckpointIcon: View {
    @Environment(\.brand) private var brand
    var systemImage: String = "bookmark.fill"

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(brand.muted)
    }
}

struct AECheckpointTrigger: View {
    @Environment(\.brand) private var brand
    var title: String = "Restore checkpoint"
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
        }
        .buttonStyle(.plain)
    }
}
