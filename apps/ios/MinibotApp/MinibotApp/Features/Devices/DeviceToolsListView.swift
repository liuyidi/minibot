import SwiftUI

struct DeviceToolsListView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        List {
            Section {
                Text(zh
                     ? "覆盖硬件、媒体、定位出行、系统平台（含推送）、增长交易等原生能力。点进详情试用或查看接入说明。"
                     : "Hardware, media, travel, system platform (incl. push), and growth/commerce. Open a tool for demos.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 4, trailing: 4))
            }

            ForEach(DeviceToolCategory.allCases) { category in
                Section(category.title(zh: zh)) {
                    ForEach(DeviceToolCatalog.tools(in: category)) { tool in
                        NavigationLink(value: tool.id) {
                            HStack(spacing: 14) {
                                Image(systemName: tool.systemImage)
                                    .font(.system(size: 17, weight: .medium))
                                    .foregroundStyle(brand.primary)
                                    .frame(width: 36, height: 36)
                                    .background(brand.lightGray)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(tool.title(zh: zh))
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(brand.text)
                                        if tool.requiresDevice {
                                            Text(zh ? "真机" : "Device")
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundStyle(brand.muted)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(brand.lightGray)
                                                .clipShape(Capsule())
                                        }
                                    }
                                    Text(tool.subtitle(zh: zh))
                                        .font(.system(size: 13))
                                        .foregroundStyle(brand.textSecondary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(brand.background)
        .navigationTitle(zh ? "设备" : "Devices")
        .navigationDestination(for: DeviceToolID.self) { id in
            if let tool = DeviceToolCatalog.tool(for: id) {
                DeviceToolDetailView(tool: tool)
            } else {
                Text("Missing tool")
            }
        }
        .toolbarBackground(brand.background, for: .navigationBar)
    }
}
