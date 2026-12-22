import SwiftUI

enum DeveloperRoute: Hashable {
    case devices
    case aiElements
}

struct DeveloperCenterView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SettingsGroup {
                    navRow(DeveloperRoute.devices, title: zh ? "设备" : "Devices", icon: "cpu")
                    navRow(DeveloperRoute.aiElements, title: "AI Elements", icon: "square.grid.2x2", showDivider: false)
                }

                Text(zh
                     ? "原生能力目录与 UI 组件预览，仅供开发调试。"
                     : "Native capability catalog and UI component gallery for development.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(zh ? "开发者中心" : "Developer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .navigationDestination(for: DeveloperRoute.self) { route in
            switch route {
            case .devices:
                DeviceToolsListView()
            case .aiElements:
                AIElementsGallery()
            }
        }
    }

    private func navRow(
        _ route: DeveloperRoute,
        title: String,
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
