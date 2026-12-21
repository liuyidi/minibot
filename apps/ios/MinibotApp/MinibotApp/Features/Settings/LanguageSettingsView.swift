import SwiftUI

struct LanguageSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            SettingsGroup {
                SettingsSelectRow(
                    title: "简体中文",
                    subtitle: "Simplified Chinese",
                    systemImage: "character.zh",
                    selected: app.preferences.language == "zh",
                    showDivider: true
                ) {
                    app.preferences.language = "zh"
                }
                SettingsSelectRow(
                    title: "English",
                    subtitle: "English",
                    systemImage: "character",
                    selected: app.preferences.language == "en",
                    showDivider: false
                ) {
                    app.preferences.language = "en"
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "语言" : "Language")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }
}
