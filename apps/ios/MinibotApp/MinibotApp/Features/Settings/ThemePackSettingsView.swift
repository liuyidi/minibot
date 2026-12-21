import SwiftUI

struct ThemePackSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(zh ? "选择界面主题包（对齐 RN brand / claude / codex）。" : "Choose a UI theme pack.")
                    .font(.system(size: 14))
                    .foregroundStyle(brand.textSecondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(ThemePack.allCases) { pack in
                        let selected = app.preferences.themePack == pack.rawValue
                        Button {
                            app.preferences.themePack = pack.rawValue
                        } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 6) {
                                    ForEach(Array(pack.swatches.enumerated()), id: \.offset) { _, color in
                                        Circle()
                                            .fill(color)
                                            .frame(width: 18, height: 18)
                                            .overlay(Circle().stroke(brand.border, lineWidth: 0.5))
                                    }
                                }
                                HStack {
                                    Text(zh ? pack.displayNameZh : pack.displayNameEn)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(brand.text)
                                    Spacer()
                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(brand.primary)
                                    }
                                }
                                Text(pack.descriptionZh)
                                    .font(.system(size: 12))
                                    .foregroundStyle(brand.textSecondary)
                                    .lineLimit(2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(brand.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(selected ? brand.primary : brand.border, lineWidth: selected ? 2 : 0.5)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "主题" : "Theme")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }
}
