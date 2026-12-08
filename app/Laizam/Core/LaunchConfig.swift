import SwiftUI

/// Launch arguments used by UI tests and screenshot runs. Ignored in normal launches
/// (nothing here does anything unless `-uitest` is passed).
///
///     -uitest                 skip the splash; enables the keys below
///     -onboarded NO           start in onboarding (default: onboarded)
///     -lang lv|en|ru
///     -scheme light|dark      force the colour scheme
///     -dusk auto|on|off       Šovakar palette (default off, so light shots are stable)
///     -seed plans             pre-fill Mani plāni (going, interested, multi-session, TBA, cancelled)
///     -tab discover|explore|plans|profile
enum LaunchConfig {
    static let args = ProcessInfo.processInfo.arguments

    static var isUITest: Bool { args.contains("-uitest") }

    /// True when the app is the host of the unit-test bundle.
    static var isUnitTest: Bool { NSClassFromString("XCTestCase") != nil }

    static func value(_ key: String) -> String? {
        guard isUITest, let i = args.firstIndex(of: "-" + key), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    static var colorScheme: ColorScheme? {
        switch value("scheme") {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }

    /// Plans seed: two overlapping "going" events tonight, an interested multi-session play,
    /// a time-TBA event, a multi-day exhibition and a cancelled event (raises the red banner).
    static let seededPlans: [String: Plan] = [
        "e01": Plan(status: .going, sessionId: "s1"),
        "e07": Plan(status: .going, sessionId: "s1"),
        "e03": Plan(status: .interested, sessionId: nil),
        "e12": Plan(status: .interested, sessionId: nil),
        "e08": Plan(status: .interested, sessionId: nil),
        "e13": Plan(status: .interested, sessionId: nil),
    ]

    @MainActor
    static func apply(to app: AppState) {
        guard isUITest else { return }
        app.onboarded = value("onboarded") != "NO"
        if let l = value("lang"), ["lv", "en", "ru"].contains(l) { app.lang = l }
        app.duskMode = value("dusk") ?? "off"
        if value("seed") == "plans" {
            app.plans = seededPlans
            app.stickers = ["first", "going", "explorer", "night", "full"]
        }
        if let t = value("tab"), let tab = AppTab(rawValue: t) { app.tab = tab }
    }
}
