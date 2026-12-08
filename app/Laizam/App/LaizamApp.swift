import SwiftUI

@main
struct LaizamApp: App {
    @StateObject private var app = AppState()

    init() {
        LZFont.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .preferredColorScheme(LaunchConfig.colorScheme)
                .onAppear { LaunchConfig.apply(to: app) }
                .task { await app.loadFeed() }
        }
    }
}
