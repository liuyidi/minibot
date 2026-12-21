import SwiftUI

struct ProfileSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(app.preferences.profileInitial)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(brand.onPrimary)
                    .frame(width: 88, height: 88)
                    .background(brand.primary)
                    .clipShape(Circle())

                SettingsGroup {
                    field(zh ? "昵称" : "Nickname", text: Binding(
                        get: { app.preferences.nickname },
                        set: { app.preferences.nickname = $0 }
                    ), placeholder: zh ? "Minibot 用户" : "Minibot User")
                    Rectangle().fill(brand.border).frame(height: 0.5).padding(.leading, 16)
                    field(zh ? "简介" : "Bio", text: Binding(
                        get: { app.preferences.bio },
                        set: { app.preferences.bio = $0 }
                    ), placeholder: zh ? "点按编辑个人资料" : "Tap to edit profile")
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "个人资料" : "Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }

    private func field(_ label: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(brand.textSecondary)
            TextField(placeholder, text: text)
                .font(.system(size: 16))
                .foregroundStyle(brand.text)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
