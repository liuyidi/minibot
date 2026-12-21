import SwiftUI

struct AboutSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @State private var showUpToDate = false
    @State private var lastFooterTap: Date?
    @State private var goServer = false

    private var zh: Bool { app.preferences.isZh }
    private let version = "0.1.0"

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                SettingsGroup {
                    Button { showUpToDate = true } label: {
                        aboutRow(zh ? "检查更新" : "Check for updates", value: "v\(version)", icon: "arrow.down.circle")
                    }
                    .buttonStyle(.plain)
                    divider

                    aboutRow(zh ? "关于应用" : "About the app", icon: "info.circle")
                    divider
                    aboutRow(zh ? "用户协议" : "Terms", icon: "doc.text")
                    divider
                    aboutRow(zh ? "隐私政策" : "Privacy", icon: "lock.shield")
                }

                Button(action: handleFooterTap) {
                    Text("Minibot iOS")
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "关于" : "About")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .alert(zh ? "已是最新版本" : "You're up to date", isPresented: $showUpToDate) {
            Button(zh ? "好" : "OK", role: .cancel) {}
        } message: {
            Text(zh ? "当前版本 v\(version)" : "Current version v\(version)")
        }
        .navigationDestination(isPresented: $goServer) {
            ServerSettingsView()
        }
    }

    private var divider: some View {
        Rectangle().fill(brand.border).frame(height: 0.5).padding(.leading, 48)
    }

    private func handleFooterTap() {
        let now = Date()
        if let last = lastFooterTap, now.timeIntervalSince(last) < 0.35 {
            lastFooterTap = nil
            goServer = true
        } else {
            lastFooterTap = now
        }
    }

    private func aboutRow(_ title: String, value: String? = nil, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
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
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(brand.textSecondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
