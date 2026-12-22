import SwiftUI

// MARK: - Tool

enum AEToolStatus: String {
    case pending
    case running
    case completed
    case error
}

struct AETool<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct AEToolHeader: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var name: String
    var status: AEToolStatus = .completed

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) { isOpen.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: statusIcon)
                    .foregroundStyle(statusColor)
                Text(name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(brand.text)
                Spacer()
                Text(status.rawValue)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(brand.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(brand.lightGray)
                    .clipShape(Capsule())
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(brand.muted)
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
        }
        .buttonStyle(.plain)
    }

    private var statusIcon: String {
        switch status {
        case .pending: return "clock"
        case .running: return "ellipsis.circle"
        case .completed: return "checkmark.circle.fill"
        case .error: return "xmark.octagon.fill"
        }
    }

    private var statusColor: Color {
        switch status {
        case .pending: return brand.muted
        case .running: return brand.yellow
        case .completed: return brand.green
        case .error: return brand.red
        }
    }
}

struct AEToolContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(.top, 10)
        }
    }
}

struct AEToolInput: View {
    @Environment(\.brand) private var brand
    var title: String = "Input"
    var json: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
            Text(json)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(brand.text)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(brand.lightGray)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

struct AEToolOutput: View {
    @Environment(\.brand) private var brand
    var title: String = "Output"
    var text: String
    var isError: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
            Text(text)
                .font(.system(size: 13))
                .foregroundStyle(isError ? brand.red : brand.text)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(brand.lightGray)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

// MARK: - Task

enum AETaskItemStatus: String {
    case pending
    case inProgress
    case completed
    case error
}

struct AETask<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct AETaskTrigger: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var title: String
    var completed: Int
    var total: Int

    var body: some View {
        Button {
            withAnimation { isOpen.toggle() }
        } label: {
            HStack {
                Image(systemName: "checklist")
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Text("\(completed)/\(total)")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(brand.textSecondary)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
            }
            .foregroundStyle(brand.text)
        }
        .buttonStyle(.plain)
    }
}

struct AETaskContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen {
            VStack(alignment: .leading, spacing: 8) { content() }
        }
    }
}

struct AETaskItem: View {
    @Environment(\.brand) private var brand
    var title: String
    var status: AETaskItemStatus = .pending

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 16)
            Text(title)
                .font(.system(size: 14))
                .foregroundStyle(brand.text)
                .strikethrough(status == .completed)
            Spacer()
        }
    }

    private var icon: String {
        switch status {
        case .pending: return "circle"
        case .inProgress: return "circle.dotted"
        case .completed: return "checkmark.circle.fill"
        case .error: return "xmark.circle.fill"
        }
    }

    private var color: Color {
        switch status {
        case .pending: return brand.muted
        case .inProgress: return brand.yellow
        case .completed: return brand.green
        case .error: return brand.red
        }
    }
}

struct AETaskItemFile: View {
    @Environment(\.brand) private var brand
    var name: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "doc.text")
                .font(.system(size: 11))
            Text(name)
                .font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(brand.textSecondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(brand.lightGray)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .padding(.leading, 24)
    }
}

// MARK: - Plan

struct AEPlan<Content: View>: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var isStreaming: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(14)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct AEPlanHeader<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { content() }
}

struct AEPlanTitle: View {
    @Environment(\.brand) private var brand
    var text: String
    var isStreaming: Bool = false

    var body: some View {
        Group {
            if isStreaming {
                AEShimmer(text: text)
            } else {
                Text(text)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(brand.text)
            }
        }
    }
}

struct AEPlanDescription: View {
    @Environment(\.brand) private var brand
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(brand.textSecondary)
    }
}

struct AEPlanTrigger: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool

    var body: some View {
        Button {
            withAnimation { isOpen.toggle() }
        } label: {
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(brand.muted)
                .rotationEffect(.degrees(isOpen ? 90 : 0))
        }
        .buttonStyle(.plain)
    }
}

struct AEPlanContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen { content() }
    }
}

struct AEPlanFooter<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { HStack { content() } }
}

struct AEPlanAction: View {
    @Environment(\.brand) private var brand
    var title: String
    var action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(brand.primary)
    }
}

// MARK: - Confirmation

enum AEConfirmationState: String {
    case approvalRequested
    case approvalResponded
    case outputDenied
    case outputAvailable
}

struct AEConfirmation<Content: View>: View {
    @Environment(\.brand) private var brand
    var state: AEConfirmationState
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var background: Color {
        switch state {
        case .approvalRequested: return brand.lightGray
        case .approvalResponded, .outputAvailable: return brand.lightGreen
        case .outputDenied: return brand.red.opacity(0.08)
        }
    }

    private var border: Color {
        switch state {
        case .outputDenied: return brand.red.opacity(0.35)
        default: return brand.border
        }
    }
}

struct AEConfirmationTitle: View {
    @Environment(\.brand) private var brand
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(brand.text)
    }
}

struct AEConfirmationRequest: View {
    @Environment(\.brand) private var brand
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(brand.textSecondary)
    }
}

struct AEConfirmationAccepted: View {
    @Environment(\.brand) private var brand
    var text: String = "Approved"

    var body: some View {
        Label(text, systemImage: "checkmark.circle.fill")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(brand.green)
    }
}

struct AEConfirmationRejected: View {
    @Environment(\.brand) private var brand
    var text: String = "Rejected"

    var body: some View {
        Label(text, systemImage: "xmark.circle.fill")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(brand.red)
    }
}

struct AEConfirmationActions<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(spacing: 8) { content() }
    }
}

struct AEConfirmationAction: View {
    @Environment(\.brand) private var brand
    var title: String
    var destructive: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(destructive ? brand.onPrimary : brand.text)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(destructive ? brand.red : brand.card)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(brand.border, lineWidth: destructive ? 0 : 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Queue

struct AEQueue<Content: View>: View {
    @Environment(\.brand) private var brand
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .padding(12)
        .background(brand.card)
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(brand.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct AEQueueSection<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { VStack(alignment: .leading, spacing: 8) { content() } }
}

struct AEQueueSectionTrigger: View {
    @Environment(\.brand) private var brand
    @Binding var isOpen: Bool
    var title: String

    var body: some View {
        Button {
            withAnimation { isOpen.toggle() }
        } label: {
            HStack {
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

struct AEQueueSectionContent<Content: View>: View {
    var isOpen: Bool
    @ViewBuilder var content: () -> Content

    var body: some View {
        if isOpen { content() }
    }
}

struct AEQueueList<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View { VStack(alignment: .leading, spacing: 8) { content() } }
}

struct AEQueueItem: View {
    @Environment(\.brand) private var brand
    var title: String
    var description: String? = nil
    var completed: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(completed ? brand.green : brand.muted)
                .frame(width: 8, height: 8)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(brand.text)
                    .strikethrough(completed)
                if let description {
                    Text(description)
                        .font(.system(size: 12))
                        .foregroundStyle(brand.textSecondary)
                }
            }
            Spacer()
        }
    }
}
