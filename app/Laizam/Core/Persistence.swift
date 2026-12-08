import Foundation
import Combine

/// What survives a relaunch: settings, onboarding answers, plans and stickers.
/// Skipped cards are session-only on purpose (HANDOFF §3: they "do not return in the same session").
struct SavedState: Codable {
    struct SavedPlan: Codable {
        var going: Bool
        var sessionId: String?
    }

    var lang: String
    var onboarded: Bool
    var duskMode: String
    var soundsOn: Bool
    var notifications: [String: Bool]
    var cities: [String]
    var interests: [String]
    var whenPref: String?
    var budgetPref: String?
    var filterCities: [String]
    var plans: [String: SavedPlan]
    var stickers: [String]
}

@MainActor
enum Persistence {
    static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("laizam-state.json")
    }

    /// Off for UI tests (launch arguments decide the state) and unit tests (clean AppState).
    static var enabled: Bool { !LaunchConfig.isUITest && !LaunchConfig.isUnitTest }

    static func load(into app: AppState) {
        guard enabled, let data = try? Data(contentsOf: url),
              let s = try? JSONDecoder().decode(SavedState.self, from: data) else { return }
        app.lang = s.lang
        app.onboarded = s.onboarded
        app.duskMode = s.duskMode
        app.soundsOn = s.soundsOn
        app.notifications = s.notifications
        app.cities = Set(s.cities)
        app.interests = Set(s.interests)
        app.whenPref = s.whenPref
        app.budgetPref = s.budgetPref
        app.filters.cities = Set(s.filterCities)
        app.plans = s.plans.reduce(into: [:]) { out, kv in
            guard app.event(kv.key) != nil else { return }       // event gone from the feed
            out[kv.key] = Plan(status: kv.value.going ? .going : .interested, sessionId: kv.value.sessionId)
        }
        app.stickers = Set(s.stickers)
    }

    static func save(_ app: AppState) {
        guard enabled else { return }
        let s = SavedState(
            lang: app.lang, onboarded: app.onboarded, duskMode: app.duskMode, soundsOn: app.soundsOn,
            notifications: app.notifications, cities: Array(app.cities).sorted(), interests: Array(app.interests).sorted(),
            whenPref: app.whenPref, budgetPref: app.budgetPref, filterCities: Array(app.filters.cities).sorted(),
            plans: app.plans.mapValues { SavedState.SavedPlan(going: $0.status == .going, sessionId: $0.sessionId) },
            stickers: Array(app.stickers).sorted())
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(s).write(to: url, options: .atomic)
        } catch {
            // Non-fatal: the app keeps working from memory.
        }
    }

    /// Saves shortly after any published change.
    static func autosave(_ app: AppState) -> AnyCancellable? {
        guard enabled else { return nil }
        return app.objectWillChange
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak app] _ in if let app { save(app) } }
    }
}
