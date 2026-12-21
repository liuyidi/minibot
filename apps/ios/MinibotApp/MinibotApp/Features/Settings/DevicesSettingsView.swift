import SwiftUI

struct DevicesSettingsView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SettingsGroup {
                    SettingsNavRow(
                        title: zh ? "本机" : "This device",
                        value: "iOS",
                        systemImage: "iphone",
                        showDivider: false
                    )
                }
                Text(zh
                     ? "设备列表与远端会话管理对齐 RN「设备管理」；当前为本地占位。"
                     : "Device list aligns with RN Devices; local placeholder for now.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "设备管理" : "Devices")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }
}
