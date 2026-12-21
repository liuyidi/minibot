import SwiftUI

@main
struct MinibotApp: App {
    @StateObject private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appModel)
                .preferredColorScheme(appModel.preferences.colorScheme)
        }
    }
}
