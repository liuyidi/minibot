import SwiftUI

enum MeRoute: Hashable {
    case profile
    case theme
    case appearance
    case language
    case account
    case devices
    case about
    case developer
    case server
}

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @State private var showLogoutConfirm = false

    private var prefs: PreferencesStore { app.preferences }
    private var zh: Bool { prefs.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                NavigationLink(value: MeRoute.profile) {
                    identityHeader
                }
                .buttonStyle(.plain)

                SettingsGroup(title: zh ? "偏好" : "Preferences") {
                    navRow(MeRoute.theme, title: zh ? "主题" : "Theme", value: prefs.themePackLabel, icon: "swatchpalette")
                    navRow(MeRoute.appearance, title: zh ? "外观" : "Appearance", value: prefs.appearanceLabel, icon: "paintpalette")
                    navRow(MeRoute.language, title: zh ? "语言" : "Language", value: prefs.languageLabel, icon: "globe", showDivider: false)
                }

                SettingsGroup(title: zh ? "账号与数据" : "Account & data") {
                    navRow(MeRoute.account, title: zh ? "账号" : "Account", value: prefs.accountHubValue, icon: "person.crop.circle")
                    navRow(MeRoute.devices, title: zh ? "设备管理" : "Devices", icon: "iphone", showDivider: false)
                }

                SettingsGroup(title: zh ? "关于" : "About") {
                    navRow(MeRoute.about, title: zh ? "关于 Minibot" : "About Minibot", value: "v0.1.0", icon: "info.circle")
                    navRow(MeRoute.developer, title: zh ? "开发者中心" : "Developer", icon: "hammer", showDivider: false)
                }

                Button {
                    showLogoutConfirm = true
                } label: {
                    Text(zh ? "退出登录" : "Log out")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(brand.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(brand.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .navigationDestination(for: MeRoute.self) { route in
            switch route {
            case .profile: ProfileSettingsView()
            case .theme: ThemePackSettingsView()
            case .appearance: AppearanceSettingsView()
            case .language: LanguageSettingsView()
            case .account: AccountSettingsView()
            case .devices: DevicesSettingsView()
            case .about: AboutSettingsView()
            case .developer: DeveloperCenterView()
            case .server: ServerSettingsView()
            }
        }
        .confirmationDialog(
            zh ? "退出登录" : "Log out",
            isPresented: $showLogoutConfirm,
            titleVisibility: .visible
        ) {
            Button(zh ? "退出登录" : "Log out", role: .destructive) {
                Task { await app.logout() }
            }
            Button(zh ? "取消" : "Cancel", role: .cancel) {}
        } message: {
            Text(zh ? "确定退出当前账号？" : "Sign out of the current account?")
        }
    }

    private var identityHeader: some View {
        HStack(spacing: 16) {
            Text(prefs.profileInitial)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(brand.onPrimary)
                .frame(width: 64, height: 64)
                .background(brand.primary)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(prefs.displayName)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(brand.heading)
                    .tracking(-0.3)

                Text(prefs.displayBio)
                    .font(.system(size: 14))
                    .foregroundStyle(brand.textSecondary)
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Circle()
                        .fill(app.connectionStatus == .open ? brand.green : brand.textSecondary)
                        .frame(width: 6, height: 6)
                    Text(connectionLabel)
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)
                }
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var connectionLabel: String {
        switch app.connectionStatus {
        case .open: return zh ? "已连接" : "Connected"
        case .connecting: return zh ? "连接中" : "Connecting"
        case .reconnecting: return zh ? "重连中" : "Reconnecting"
        case .error: return zh ? "错误" : "Error"
        case .closed: return zh ? "已断开" : "Closed"
        case .idle: return zh ? "空闲" : "Idle"
        }
    }

    private func navRow(
        _ route: MeRoute,
        title: String,
        value: String? = nil,
        icon: String,
        showDivider: Bool = true
    ) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 17))
                    .foregroundStyle(brand.textSecondary)
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(brand.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let value {
                    Text(value)
                        .font(.system(size: 15))
                        .foregroundStyle(brand.textSecondary)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(brand.textSecondary)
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
