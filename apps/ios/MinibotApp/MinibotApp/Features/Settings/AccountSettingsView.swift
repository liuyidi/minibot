import SwiftUI

struct AccountSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @State private var showLogin = false

    private var zh: Bool { app.preferences.isZh }
    private var signedIn: Bool { !app.preferences.accessToken.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SettingsGroup {
                    SettingsNavRow(
                        title: zh ? "登录状态" : "Sign-in",
                        value: signedIn
                            ? (app.preferences.isGuest
                               ? (zh ? "Demo 访客" : "Demo guest")
                               : (zh ? "已登录" : "Signed in"))
                            : (zh ? "未登录" : "Signed out"),
                        systemImage: "person.crop.circle",
                        showDivider: !app.preferences.authEmail.isEmpty
                    )
                    if !app.preferences.authEmail.isEmpty {
                        SettingsNavRow(
                            title: zh ? "邮箱" : "Email",
                            value: app.preferences.authEmail,
                            systemImage: "envelope",
                            showDivider: false
                        )
                    }
                }

                if signedIn {
                    Text(zh
                         ? "Access Token 已写入 Keychain，Gateway bootstrap 会自动带 Bearer。"
                         : "Access Token is in Keychain; Gateway bootstrap uses Bearer automatically.")
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)
                } else {
                    Text(zh
                         ? "登录 mini-auth 后即可连接云端 Gateway；也可在「服务器」粘贴 Gateway secret。"
                         : "Sign in with mini-auth for cloud Gateway, or paste a Gateway secret in Server settings.")
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)

                    Button {
                        showLogin = true
                    } label: {
                        Text(zh ? "登录 / 注册" : "Sign in / Register")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(brand.onPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(brand.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                NavigationLink(value: MeRoute.server) {
                    Text(zh ? "打开服务器设置" : "Open server settings")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(brand.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(brand.lightGray)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "账号" : "Account")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .fullScreenCover(isPresented: $showLogin) {
            LoginView()
                .environmentObject(app)
        }
    }
}
