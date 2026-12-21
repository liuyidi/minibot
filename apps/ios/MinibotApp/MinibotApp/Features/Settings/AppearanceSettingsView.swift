import SwiftUI

struct AppearanceSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    private var options: [(id: String, title: String, desc: String, icon: String)] {
        [
            ("system", zh ? "跟随系统" : "System", zh ? "与系统外观保持一致" : "Match system appearance", "iphone"),
            ("light", zh ? "浅色" : "Light", zh ? "始终使用浅色模式" : "Always use light mode", "sun.max"),
            ("dark", zh ? "深色" : "Dark", zh ? "始终使用深色模式" : "Always use dark mode", "moon"),
        ]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(zh ? "选择应用的明暗外观。" : "Choose the app light/dark appearance.")
                    .font(.system(size: 14))
                    .foregroundStyle(brand.textSecondary)

                SettingsGroup {
                    ForEach(Array(options.enumerated()), id: \.element.id) { index, option in
                        SettingsSelectRow(
                            title: option.title,
                            subtitle: option.desc,
                            systemImage: option.icon,
                            selected: app.preferences.appearance == option.id,
                            showDivider: index < options.count - 1
                        ) {
                            app.preferences.appearance = option.id
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "外观" : "Appearance")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }
}
