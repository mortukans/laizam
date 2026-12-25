import Foundation
import Combine

/// What survives a relaunch: settings, onboarding answers, plans and stickers.
/// Skipped cards are session-only on purpose (HANDOFF §3: they "do not return in the same session").
struct SavedState: Codable {
    struct SavedPlan: Codable {
        var going: Bool
        var sessionId: String?
        /// Last known copy of the event, so a plan outlives the event's stay in the feed.
        var event: Event?

        init(going: Bool, sessionId: String?, event: Event?) {
            self.going = going
            self.sessionId = sessionId
            self.event = event
        }

        /// An event copy written by another version must never cost the user the plan itself.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            going = try c.decode(Bool.self, forKey: .going)
            sessionId = try c.decodeIfPresent(String.self, forKey: .sessionId)
            event = try? c.decodeIfPresent(Event.self, forKey: .event)
        }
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
            out[kv.key] = Plan(status: kv.value.going ? .going : .interested, sessionId: kv.value.sessionId)
        }
        // The feed is laid over these copies in AppState.adopt.
        app.events = s.plans.values.compactMap(\.event)
        app.stickers = Set(s.stickers)
    }

    static func save(_ app: AppState) {
        guard enabled else { return }
        let s = SavedState(
            lang: app.lang, onboarded: app.onboarded, duskMode: app.duskMode, soundsOn: app.soundsOn,
            notifications: app.notifications, cities: Array(app.cities).sorted(), interests: Array(app.interests).sorted(),
            whenPref: app.whenPref, budgetPref: app.budgetPref, filterCities: Array(app.filters.cities).sorted(),
            plans: app.plans.reduce(into: [:]) { out, kv in
                out[kv.key] = SavedState.SavedPlan(going: kv.value.status == .going, sessionId: kv.value.sessionId, event: app.event(kv.key))
            },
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
