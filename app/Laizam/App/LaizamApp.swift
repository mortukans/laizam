import SwiftUI

@main
struct LaizamApp: App {
    @StateObject private var app = AppState()
    @Environment(\.scenePhase) private var phase

    private let minute = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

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
                .onReceive(minute) { _ in app.checkDay() }
                .onChange(of: phase) { old, new in
                    if new == .background { Persistence.save(app) }
                    if new == .active && old != .active { Task { await app.resume() } }
                }
        }
    }
}
