import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var tab: MainTab = .chat

    var body: some View {
        let pack = app.preferences.themePackId
        let brand = pack.palette(scheme: colorScheme)

        Group {
            if app.needsLogin {
                LoginView()
            } else {
                VStack(spacing: 0) {
                    Group {
                        switch tab {
                        case .chat:
                            NavigationStack {
                                SessionsView()
                            }
                        case .devices:
                            NavigationStack {
                                DeviceToolsListView()
                            }
                        case .me:
                            NavigationStack {
                                SettingsView()
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(brand.background)

                    MainTabBar(selection: $tab)
                }
                .brandPalette(colorScheme, pack: pack)
                .background(brand.background)
                .ignoresSafeArea(.keyboard)
                .task {
                    await app.ensureReady()
                }
            }
        }
    }
}
