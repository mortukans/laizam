import Foundation

enum TimePrecision: String, Codable { case exact, dateOnly, allDay, tba }
enum PriceType: String, Codable { case free, fixed, from, range, unknown }
enum EventStatus: String, Codable { case scheduled, postponed, cancelled }
enum PlanStatus { case interested, going }

struct Price: Hashable, Codable {
    let type: PriceType
    let min: Double?
    let max: Double?
}

struct EventSession: Identifiable, Hashable, Codable {
    let id: String
    let date: Date
    /// Last day of a multi-day run (exhibition, festival); nil for a single day.
    let until: Date?
    let start: String?
    let end: String?
    let precision: TimePrecision
    /// Ticket page of this very performance; theatres sell every date separately.
    var ticketURL: URL? = nil

    var lastDay: Date { until ?? date }
    var hasClockTime: Bool { precision == .exact && start != nil }

    /// Finished events never enter the deck (HANDOFF §3). Without an end time an event counts as
    /// over 4 h after its start; a run of several days is over when its last day is.
    func isOver(at moment: DateKit.Moment = DateKit.moment) -> Bool {
        if lastDay != moment.today { return lastDay < moment.today }
        guard until == nil, precision == .exact, let start else { return false }
        let from = DateKit.minutes(start)
        guard let end else { return moment.minutes >= from + 240 }
        let to = DateKit.minutes(end)
        return to > from && moment.minutes >= to      // to <= from: ends after midnight
    }

    /// When a plan leaves Mani plāni: after its last day, but a party from 22:00 to 03:00 stays
    /// until it ends instead of vanishing at midnight.
    func hasPassed(at moment: DateKit.Moment = DateKit.moment) -> Bool {
        guard lastDay < moment.today else { return false }
        let yesterday = DateKit.calendar.date(byAdding: .day, value: -1, to: moment.today)
        guard lastDay == yesterday, until == nil, precision == .exact, let start else { return true }
        let from = DateKit.minutes(start)
        var to = end.map(DateKit.minutes) ?? from + 240
        if to <= from { to += 1440 }
        return moment.minutes + 1440 >= to
    }
}

struct Event: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let short: String
    let desc: String
    let cats: [String]
    let sub: String?
    let city: String
    let venue: String
    let addr: String
    let hasGeo: Bool
    var sessions: [EventSession]
    let price: Price
    let status: EventStatus
    let wasDate: Date?
    let age: String?
    let kids: Bool
    let outdoor: Bool
    let limited: Bool
    let org: String
    let verifiedDaysAgo: Int?
    let poster: String
    let portrait: Bool
    let bg: String
    let fg: String
    let accent: String
    /// Official event / ticket page. nil for DEMO events → the explanatory sheet is shown instead.
    var ticketURL: URL? = nil
    /// Page the information was taken from (Informācijas avots).
    var sourceURL: URL? = nil
    /// Remote poster from the source (scraped feed). Bundled DEMO posters use `poster` instead.
    var imageURL: URL? = nil
    /// Real venue coordinates. Without them no pin is drawn (never a city centre).
    var lat: Double? = nil
    var lon: Double? = nil
    /// Where the information was taken from, e.g. "Ticketshop".
    var sourceName: String? = nil
    /// When the scraper last saw the event; `verifiedDaysAgo` alone goes stale in a saved copy.
    var verifiedAt: Date? = nil

    var isDemo: Bool { !poster.isEmpty }

    // Equality compares every field: SwiftUI skips a view whose event "did not change", so with
    // equal ids alone an open page kept the old time after the feed moved or cancelled the event.
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct Plan: Hashable {
    var status: PlanStatus
    var sessionId: String?
}

enum WhenFilter: String, CaseIterable, Hashable {
    case any, today, tomorrow, dayAfter, week, weekend, nextWeek, month, next30, date

    var copyKey: String {
        switch self {
        case .any: return "anytime"
        case .today: return "today"
        case .tomorrow: return "tomorrow"
        case .dayAfter: return "dayafter"
        case .week: return "thisWeek"
        case .weekend: return "weekend"
        case .nextWeek: return "nextWeek"
        case .month: return "thisMonth"
        case .next30: return "next30"
        case .date: return "oneDate"
        }
    }
    static var presets: [WhenFilter] { [.any, .today, .tomorrow, .dayAfter, .week, .weekend, .nextWeek, .month, .next30] }
}

enum PriceFilter: Hashable {
    case all, free, upTo(Int)
}

struct Filters: Hashable {
    var when: WhenFilter = .any
    var date: Date? = nil
    var cities: Set<String> = []
    var cats: Set<String> = []
    var price: PriceFilter = .all
    var includeUnknownPrice = true
    var kids = false
    var outdoor = false
    var query = ""

    var extraCount: Int {
        (cats.isEmpty ? 0 : 1) + (price == .all ? 0 : 1) + (kids ? 1 : 0) + (outdoor ? 1 : 0)
    }
}

enum AppTab: String, CaseIterable, Hashable { case discover, explore, plans, profile }

enum SettingsPage: String, Hashable { case interests, cities, language, notifications, accessibility, privacy, help }

enum Route: Hashable {
    case event(String)
    case category(String)
    case settings(SettingsPage)
    case submit
    case submissions
    case surfaces
}

struct Submission: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var statusKey: String
    var reasonKey: String? = nil
}

struct ToastData: Identifiable {
    let id = UUID()
    let text: String
    let symbol: String
    let undo: (() -> Void)?
}

struct FlyingStub: Identifiable {
    let id = UUID()
    let event: Event
    let from: CGRect
}

struct Sticker: Identifiable, Hashable {
    let id: String
    let symbol: String
    let bg: String
    let fg: String

    static let all: [Sticker] = [
        Sticker(id: "first", symbol: "heart.fill", bg: "#FF5A1F", fg: "#1A1333"),
        Sticker(id: "going", symbol: "checkmark", bg: "#5B3DF5", fg: "#FFFFFF"),
        Sticker(id: "explorer", symbol: "rectangle.stack.fill", bg: "#FFD23F", fg: "#1A1333"),
        Sticker(id: "traveller", symbol: "map.fill", bg: "#12355B", fg: "#FFF7EC"),
        Sticker(id: "night", symbol: "moon.stars.fill", bg: "#1A1333", fg: "#FFD23F"),
        Sticker(id: "full", symbol: "ticket.fill", bg: "#B3122F", fg: "#FFF7EC"),
    ]
}

/// All date maths runs in Latvian time with Monday as the first weekday.
enum DateKit {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Riga") ?? .current
        c.firstWeekday = 2
        return c
    }()

    /// "Now" for the whole app; tests replace it (New Year's Eve, late evening).
    static var now: () -> Date = { LaunchConfig.clock ?? Date() }

    static var today: Date { calendar.startOfDay(for: now()) }

    /// Today and the minutes since midnight, taken once per list so long lists stay cheap.
    struct Moment { let today: Date; let minutes: Int }

    static var moment: Moment {
        let date = now()
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return Moment(today: calendar.startOfDay(for: date), minutes: (c.hour ?? 0) * 60 + (c.minute ?? 0))
    }

    static func day(_ offset: Int) -> Date {
        calendar.date(byAdding: .day, value: offset, to: today) ?? today
    }

    /// 0 = Monday … 6 = Sunday
    static func weekdayIndex(_ date: Date) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    /// Weekday `index` (0 = Monday) of next week.
    static func nextWeek(_ index: Int) -> Date {
        day(7 - weekdayIndex(today) + index)
    }

    static func diff(_ date: Date) -> Int {
        calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day ?? 0
    }

    static func key(_ date: Date) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    static func minutes(_ clock: String) -> Int {
        let parts = clock.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return 0 }
        return h * 60 + m
    }

    static var hourNow: Int { calendar.component(.hour, from: now()) }
}
