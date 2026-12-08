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
///     -open e03               push that event's detail on the current tab
///     -quick today            Atklāt "Šodien" quick filter (puts tonight's events on top)
///     -reduceMotion YES       behave as if Reduce Motion is on
///     -front e01              put that event on top of the deck
///     -data feed              use the live scraped feed instead of the DEMO set
///     -route submit           open Pievienot pasākumu; -submitStep N starts it at step N
enum LaunchConfig {
    static let args = ProcessInfo.processInfo.arguments

    static var isUITest: Bool { args.contains("-uitest") }

    /// True when the app is the host of the unit-test bundle.
    static var isUnitTest: Bool { NSClassFromString("XCTestCase") != nil }

    static func value(_ key: String) -> String? {
        guard isUITest, let i = args.firstIndex(of: "-" + key), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    static var reduceMotion: Bool { value("reduceMotion") == "YES" }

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
        if value("quick") == "today" { app.filters.when = .today }
        if let f = value("front"), app.event(f) != nil { app.front = f }
        if let id = value("open"), app.event(id) != nil { app.open(.event(id)) }
        if value("route") == "submit" { app.open(.submit) }
    }
}

private struct LZReduceMotionKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// System Reduce Motion, or the -reduceMotion YES launch argument (screenshot runs).
    var lzReduceMotion: Bool {
        get { self[LZReduceMotionKey.self] }
        set { self[LZReduceMotionKey.self] = newValue }
    }
}
