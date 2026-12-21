import SwiftUI

struct SettingsGroup<Content: View>: View {
    @Environment(\.brand) private var brand
    let title: String?
    @ViewBuilder let content: Content

    init(title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(brand.textSecondary)
                    .tracking(0.2)
                    .padding(.horizontal, 4)
            }
            VStack(spacing: 0) {
                content
            }
            .background(brand.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(brand.border, lineWidth: 0.5)
            )
        }
    }
}

struct SettingsNavRow: View {
    @Environment(\.brand) private var brand
    let title: String
    var value: String? = nil
    var systemImage: String
    var showDivider: Bool = true
    var destructive: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(destructive ? brand.red : brand.textSecondary)
                    .frame(width: 20)

                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(destructive ? brand.red : brand.text)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if let value {
                    Text(value)
                        .font(.system(size: 15))
                        .foregroundStyle(brand.textSecondary)
                        .lineLimit(1)
                }

                if action != nil, !destructive {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(brand.textSecondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if showDivider {
                Rectangle()
                    .fill(brand.border)
                    .frame(height: 0.5)
                    .padding(.leading, 48)
            }
        }
    }
}

struct SettingsSelectRow: View {
    @Environment(\.brand) private var brand
    let title: String
    var subtitle: String? = nil
    var systemImage: String
    let selected: Bool
    var showDivider: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 17))
                    .foregroundStyle(selected ? brand.primary : brand.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(brand.background)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(brand.text)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(brand.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(brand.primary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if showDivider {
                Rectangle()
                    .fill(brand.border)
                    .frame(height: 0.5)
                    .padding(.leading, 56)
            }
        }
    }
}
