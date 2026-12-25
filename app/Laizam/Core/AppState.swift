import SwiftUI
import Combine

/// Single source of truth. The feed comes from Core/Feed, what survives a relaunch is in Core/Persistence.
@MainActor
final class AppState: ObservableObject {
    // MARK: Settings
    @Published var lang = "lv"
    @Published var onboarded = false
    @Published var duskMode = "auto"          // auto | on | off
    @Published var soundsOn = true { didSet { Sound.enabled = soundsOn } }
    @Published var notifications: [String: Bool] = ["n1": false, "n2": false, "n3": false, "n4": false]
    @Published var notificationsAllowed = false

    // MARK: Personalisation
    @Published var cities: Set<String> = ["riga"]
    @Published var interests: Set<String> = []
    @Published var whenPref: String? = nil
    @Published var budgetPref: String? = nil

    // MARK: Navigation
    @Published var tab: AppTab = .discover
    @Published var pathDiscover: [Route] = []
    @Published var pathExplore: [Route] = []
    @Published var pathPlans: [Route] = []
    @Published var pathProfile: [Route] = []

    // MARK: Content and plans
    /// The scraped feed plus the last known copy of planned events. Tests use the DEMO set.
    @Published var events: [Event] = []
    @Published var feedState: FeedState = .loading
    enum FeedState { case demo, loading, cached, live, failed }
    /// When the scraper made the feed on screen.
    @Published var feedDate: Date? = nil
    private var fetching = false
    private var lastFetch: Date? = nil
    /// Changes at midnight, so an open app moves on to the new day.
    @Published var dayKey = DateKit.key(DateKit.today)
    @Published var filters = Filters(cities: ["riga"])
    @Published var explore = Filters()
    @Published var seen: Set<String> = []
    @Published var plans: [String: Plan] = [:]
    @Published var history: [(id: String, saved: Bool)] = []
    @Published var front: String? = nil
    @Published var offline = false
    /// Made-up examples of every status for tests and design shots only.
    @Published var submissions: [Submission] = LaunchConfig.isUITest ? [
        Submission(title: "Adventes koncerts baznīcā", statusKey: "stPub"),
        Submission(title: "Ziemas tirdziņš pagalmā", statusKey: "stFix", reasonKey: "fixReason"),
        Submission(title: "Jaungada ballīte", statusKey: "stRej", reasonKey: "rejReason"),
    ] : []

    // MARK: Transient effects
    @Published var toast: ToastData? = nil
    @Published var flying: FlyingStub? = nil
    @Published var slamCount = 0
    @Published var confettiCount = 0
    @Published var tabBump = 0
    @Published var stickers: Set<String> = []
    @Published var newSticker: Sticker? = nil
    var confettiOrigin = CGPoint(x: 200, y: 300)
    /// Global frames reported by views (ticket stub, Mani plāni tab icon). Not published on purpose.
    var frames: [String: CGRect] = [:]

    private var autosave: AnyCancellable?

    init() {
        if LaunchConfig.isUITest || LaunchConfig.isUnitTest {
            events = Demo.events()
            feedState = .demo
        }
        // Saved plans first (with their own copy of each event), then the saved feed on top.
        Persistence.load(into: self)
        if feedState != .demo, let cached = Feed.cached(), !cached.events.isEmpty {
            adopt(cached.events)
            feedDate = cached.generatedAt
            feedState = .cached
        }
        autosave = Persistence.autosave(self)
    }

    // MARK: Copy
    var langIndex: Int { ["lv", "en", "ru"].firstIndex(of: lang) ?? 0 }

    func t(_ key: String) -> String {
        guard let row = COPY[key], row.count == 3 else { return key }
        return row[langIndex]
    }

    func t(_ key: String, _ values: [String: String]) -> String {
        var s = t(key)
        for (k, v) in values { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        return s
    }

    func cat(_ id: String) -> String {
        Demo.categories.first { $0.id == id }?.names[langIndex] ?? id
    }

    func catSymbol(_ id: String) -> String {
        Demo.categories.first { $0.id == id }?.symbol ?? "ellipsis"
    }

    func cityName(_ id: String) -> String {
        Demo.cities.first { $0.id == id }?.name ?? id
    }

    /// "Venue · City", or just the venue when the city is unknown.
    func placeLine(_ e: Event) -> String {
        let city = cityName(e.city)
        if e.venue.isEmpty { return city.isEmpty ? t("allLatvia") : city }
        return city.isEmpty ? e.venue : "\(e.venue) · \(city)"
    }

    /// "12 €", "12,50 €" (EN: "12.50 €").
    func euro(_ v: Double, sign: Bool = true) -> String {
        let whole = v.rounded() == v
        var s = whole ? String(Int(v)) : String(format: "%.2f", v)
        if lang != "en" { s = s.replacingOccurrences(of: ".", with: ",") }
        return sign ? "\(s) €" : s
    }

    // MARK: Feed
    /// Downloads the feed. Tests keep the DEMO set unless they ask for `-data feed`.
    func loadFeed() async {
        guard LaunchConfig.value("data") == "feed" || (!LaunchConfig.isUITest && !LaunchConfig.isUnitTest) else { return }
        guard !fetching else {
            if feedState == .loading { watchSlowNetwork() }        // "Mēģināt vēlreiz" while still waiting
            return
        }
        fetching = true
        defer { fetching = false }
        if feedState == .demo || feedState == .failed { feedState = .loading }
        if feedState == .loading {
            if feedDate == nil { events = events.filter { plans[$0.id] != nil } }
            watchSlowNetwork()
        }
        do {
            let fresh = try await Feed.fetch()
            adopt(fresh.events)
            feedDate = fresh.generatedAt
            feedState = .live
            lastFetch = DateKit.now()
            offline = false
        } catch {
            if feedState == .loading { feedState = .failed }
            offline = true
        }
    }

    /// Slow network: 8 s of skeleton, then the offline state (STATE_MATRIX). A late answer still wins.
    private func watchSlowNetwork() {
        offline = false
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 8_000_000_000)
            guard let self, self.feedState == .loading else { return }
            self.offline = true
        }
    }

    /// False until the first feed is here; then the app shows a skeleton or the offline state.
    var hasFeed: Bool { feedState != .loading && feedState != .failed }

    /// Moves an app that stays open over midnight on to the new day.
    func checkDay() {
        let key = DateKit.key(DateKit.today)
        guard key != dayKey else { return }
        dayKey = key
        dropFinishedPlans()
    }

    /// Back in the foreground: new day, or the feed is older than an hour, or we were offline.
    func resume() async {
        checkDay()
        if !offline, let last = lastFetch, DateKit.now().timeIntervalSince(last) < 3600 { return }
        await loadFeed()
    }

    /// The nightly scrape missed at least two nights: say how old the list is.
    var staleFeedDate: Date? {
        guard let d = feedDate, DateKit.diff(d) <= -3 else { return nil }
        return d
    }

    /// Replaces the event list without losing plans: a planned event that left the feed keeps its
    /// last known copy, and plans follow events whose id changed (build 2 saved one id per performance).
    func adopt(_ fresh: [Event]) {
        let top = front ?? deck.first?.id
        var list = fresh
        var kept: [String: Plan] = [:]
        for (id, plan) in plans {
            let old = events.first { $0.id == id }
            guard let i = Self.find(id, plan, old, in: list) else {
                if let old {
                    list.append(old)
                    kept[id] = plan
                }
                continue
            }
            var chosen = plan.sessionId
            if plan.status == .going, !list[i].sessions.contains(where: { $0.id == chosen }) {
                let s = old?.sessions.first { $0.id == chosen }
                if list[i].sessions.contains(where: { $0.id == id }) {
                    chosen = id                                   // plan saved by build 2
                } else if let s, let same = list[i].sessions.first(where: { $0.date == s.date && $0.start == s.start }) {
                    chosen = same.id                              // same performance, renamed or in another hall
                } else if list[i].sessions.count == 1, (old?.sessions.count ?? 1) == 1, s?.hasPassed() != true {
                    chosen = list[i].sessions[0].id               // the only performance was moved
                } else if let s {
                    list[i].sessions = (list[i].sessions + [s]).sorted { $0.date < $1.date }
                }
            }
            let next = Plan(status: plan.status, sessionId: chosen)
            if kept[list[i].id]?.status != .going { kept[list[i].id] = next }
        }
        events = list
        if plans != kept { plans = kept }
        dropFinishedPlans()
        if let top, event(top) != nil { front = top }             // the card in the user's hand stays
    }

    private static func find(_ id: String, _ plan: Plan, _ old: Event?, in list: [Event]) -> Int? {
        if plan.status == .going, let s = plan.sessionId, let i = list.firstIndex(where: { $0.sessions.contains { $0.id == s } }) { return i }
        if let i = list.firstIndex(where: { $0.id == id || $0.sessions.contains { $0.id == id } }) { return i }
        guard let ids = old.map({ Set($0.sessions.map(\.id)) }) else { return nil }
        // DEMO-style positions ("s1") say nothing about identity.
        if let i = list.firstIndex(where: { $0.sessions.contains { $0.id.count > 4 && ids.contains($0.id) } }) { return i }
        // The source corrected the title or the hall, which changes every id: same page, same day.
        // Several matches mean the page is a list of events and proves nothing.
        guard let old, let page = old.sourceURL else { return nil }
        let days = Set((old.sessions.first { $0.id == plan.sessionId }.map { [$0] } ?? old.sessions).map(\.date))
        let same = list.indices.filter { list[$0].sourceURL == page && list[$0].sessions.contains { days.contains($0.date) } }
        return same.count == 1 ? same[0] : nil
    }

    /// Plans of past days leave Mani plāni, as they always did when the feed dropped the event.
    private func dropFinishedPlans() {
        let now = DateKit.moment
        let left = plans.filter { id, _ in event(id).map { !planSession($0).hasPassed(at: now) } ?? false }
        if left.count != plans.count { plans = left }
    }

    func event(_ id: String) -> Event? { events.first { $0.id == id } }

    // MARK: Theme
    var duskActive: Bool {
        if duskMode == "on" { return true }
        if duskMode == "off" { return false }
        let h = DateKit.hourNow
        return h >= 17 || h < 4
    }

    func palette(_ scheme: ColorScheme) -> Palette {
        if scheme == .dark { return .dark }
        return duskActive ? .dusk : .light
    }

    // MARK: Dates
    private static let lvWeekdays = ["Svētdien", "Pirmdien", "Otrdien", "Trešdien", "Ceturtdien", "Piektdien", "Sestdien"]
    private static let lvMonthsLoc = ["janvārī", "februārī", "martā", "aprīlī", "maijā", "jūnijā", "jūlijā", "augustā", "septembrī", "oktobrī", "novembrī", "decembrī"]
    private static let lvMonthsShort = ["janv.", "febr.", "marts", "apr.", "maijs", "jūn.", "jūl.", "aug.", "sept.", "okt.", "nov.", "dec."]
    private static let lvMonths = ["Janvāris", "Februāris", "Marts", "Aprīlis", "Maijs", "Jūnijs", "Jūlijs", "Augusts", "Septembris", "Oktobris", "Novembris", "Decembris"]

    var weekdayHeaders: [String] {
        switch lang {
        case "en": return ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
        case "ru": return ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
        default: return ["P", "O", "T", "C", "Pk", "S", "Sv"]
        }
    }

    private func formatted(_ date: Date, _ template: String) -> String {
        let f = DateFormatter()
        f.calendar = DateKit.calendar
        f.timeZone = DateKit.calendar.timeZone
        f.locale = Locale(identifier: lang == "ru" ? "ru_RU" : "en_US")
        f.setLocalizedDateFormatFromTemplate(template)
        let s = f.string(from: date)
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    /// Dates almost a year away need the year: "3. jūnijā" would read as the coming June.
    private func needsYear(_ date: Date) -> Bool { abs(DateKit.diff(date)) > 300 }

    func longDate(_ date: Date) -> String {
        let far = needsYear(date)
        guard lang == "lv" else { return formatted(date, (lang == "ru" ? "EEEEdMMMM" : "EEEEMMMd") + (far ? "yyyy" : "")) }
        let c = DateKit.calendar.dateComponents([.weekday, .day, .month, .year], from: date)
        if far { return "\(Self.lvWeekdays[(c.weekday ?? 1) - 1]), \(c.year ?? 0). gada \(c.day ?? 1). \(Self.lvMonthsLoc[(c.month ?? 1) - 1])" }
        return "\(Self.lvWeekdays[(c.weekday ?? 1) - 1]), \(c.day ?? 1). \(Self.lvMonthsLoc[(c.month ?? 1) - 1])"
    }

    func shortDate(_ date: Date) -> String {
        let far = needsYear(date)
        guard lang == "lv" else { return formatted(date, far ? "dMMMyyyy" : "dMMM") }
        let c = DateKit.calendar.dateComponents([.day, .month, .year], from: date)
        return "\(c.day ?? 1). \(Self.lvMonthsShort[(c.month ?? 1) - 1])\(far ? " \(c.year ?? 0)" : "")"
    }

    func monthTitle(_ date: Date) -> String {
        guard lang == "lv" else { return formatted(date, "LLLLyyyy") }
        let c = DateKit.calendar.dateComponents([.year, .month], from: date)
        return "\(Self.lvMonths[(c.month ?? 1) - 1]) \(c.year ?? 2026)"
    }

    func relativeDay(_ date: Date) -> String {
        switch DateKit.diff(date) {
        case 0: return t("today")
        case 1: return t("tomorrow")
        default: return longDate(date)
        }
    }

    // MARK: Event presentation
    func nextSession(_ e: Event) -> EventSession {
        let now = DateKit.moment
        return e.sessions.first { !$0.isOver(at: now) } ?? e.sessions[e.sessions.count - 1]
    }

    /// Sessions that can still be chosen, plus the one already chosen.
    func openSessions(_ e: Event) -> [EventSession] {
        let now = DateKit.moment
        let chosen = plans[e.id]?.sessionId
        let open = e.sessions.filter { !$0.isOver(at: now) || $0.id == chosen }
        return open.isEmpty ? [nextSession(e)] : open
    }

    /// The session a card or row shows: the planned one, otherwise the first that fits the filters,
    /// so a "weekend" list never shows Tuesday's performance.
    func shownSession(_ e: Event, _ f: Filters) -> EventSession {
        if plans[e.id] != nil { return planSession(e) }
        if let r = range(f) {
            let now = DateKit.moment
            if let s = e.sessions.first(where: { !$0.isOver(at: now) && $0.date <= r.1 && $0.lastDay >= r.0 }) { return s }
        }
        return nextSession(e)
    }

    /// "{n} seansi", with the Latvian singular for 21, 31, …
    func sessionsText(_ n: Int) -> String {
        if lang == "lv" && n % 10 == 1 && n % 100 != 11 { return "\(n) seanss" }
        return t("sessions", ["n": "\(n)"])
    }

    /// "Data checked" day of the source.
    func verifiedDay(_ e: Event) -> Date? { e.verifiedAt ?? e.verifiedDaysAgo.map { DateKit.day(-$0) } }

    /// The session that represents the event in plans: the chosen one, otherwise the next upcoming.
    func planSession(_ e: Event) -> EventSession {
        if let id = plans[e.id]?.sessionId, let s = e.sessions.first(where: { $0.id == id }) { return s }
        return nextSession(e)
    }

    func dateLine(_ s: EventSession) -> String {
        if let until = s.until { return "\(shortDate(s.date)) – \(shortDate(until))" }
        return relativeDay(s.date)
    }

    /// nil means the time is unknown. Never render nil as "all day".
    func timeLine(_ s: EventSession) -> String? {
        switch s.precision {
        case .exact:
            guard let start = s.start else { return nil }
            if let end = s.end { return "\(start)–\(end)" }
            return start
        case .allDay: return t("allDay")
        case .dateOnly, .tba: return nil
        }
    }

    func priceText(_ e: Event) -> String {
        let p = e.price
        switch p.type {
        case .free: return t("free")
        case .fixed: return euro(p.min ?? 0)
        case .from: return "\(t("from")) \(euro(p.min ?? 0))"
        case .range: return "\(euro(p.min ?? 0, sign: false))–\(euro(p.max ?? 0))"
        case .unknown: return t("priceUnknown")
        }
    }

    func isTonight(_ e: Event) -> Bool {
        let s = nextSession(e)
        guard DateKit.diff(s.date) == 0, s.precision == .exact, let start = s.start else { return false }
        return start >= "17:00"
    }

    func planDate(_ e: Event) -> Date {
        let s = planSession(e)
        if s.until != nil && s.date < DateKit.today { return DateKit.today }
        return s.date
    }

    // MARK: Filtering
    func range(_ f: Filters) -> (Date, Date)? {
        let today = DateKit.today
        let wd = DateKit.weekdayIndex(today)
        let sunday = DateKit.day(6 - wd)
        switch f.when {
        case .any: return nil
        case .today: return (today, today)
        case .tomorrow: return (DateKit.day(1), DateKit.day(1))
        case .dayAfter: return (DateKit.day(2), DateKit.day(2))
        case .week: return (today, sunday)
        case .weekend: return (wd >= 5 ? today : DateKit.day(5 - wd), sunday)
        case .nextWeek: return (DateKit.day(7 - wd), DateKit.day(13 - wd))
        case .month:
            let r = DateKit.calendar.range(of: .day, in: .month, for: today)
            let dayNow = DateKit.calendar.component(.day, from: today)
            return (today, DateKit.day((r?.count ?? 30) - dayNow))
        case .next30: return (today, DateKit.day(30))
        case .date:
            guard let d = f.date else { return nil }
            return (d, d)
        }
    }

    private func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "lv_LV"))
            .lowercased().replacingOccurrences(of: "z", with: "s")
    }

    func matches(_ e: Event, _ f: Filters, includeCancelled: Bool = false) -> Bool {
        matches(e, f, includeCancelled: includeCancelled, range: range(f), now: DateKit.moment)
    }

    /// The same rule for a whole list; "today" and the date range are worked out once.
    func filtered(_ f: Filters) -> [Event] {
        let r = range(f), now = DateKit.moment
        return events.filter { matches($0, f, includeCancelled: false, range: r, now: now) }
    }

    private func matches(_ e: Event, _ f: Filters, includeCancelled: Bool, range: (Date, Date)?, now: DateKit.Moment) -> Bool {
        if e.status == .cancelled && !includeCancelled { return false }
        if !f.cities.isEmpty && !f.cities.contains(e.city) { return false }
        if !f.cats.isEmpty && f.cats.isDisjoint(with: e.cats) { return false }
        switch f.price {
        case .all: break
        case .free:
            if e.price.type != .free { return false }
        case .upTo(let cap):
            if e.price.type == .unknown {
                if !f.includeUnknownPrice { return false }
            } else if e.price.type != .free && (e.price.min ?? 0) > Double(cap) {
                return false
            }
        }
        if f.kids && !e.kids { return false }
        if f.outdoor && !e.outdoor { return false }
        // Finished performances never match, whatever the dates (a saved feed can be days old).
        guard e.sessions.contains(where: { s in
            !s.isOver(at: now) && (range.map { s.date <= $0.1 && s.lastDay >= $0.0 } ?? true)
        }) else { return false }
        let q = f.query.trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            var parts: [String] = [e.title, cityName(e.city), e.venue, e.sub ?? ""]
            for c in e.cats { parts.append(contentsOf: Demo.categories.first { $0.id == c }?.names ?? []) }
            let hay = fold(parts.joined(separator: " "))
            for word in fold(q).split(separator: " ") where !hay.contains(word) { return false }
        }
        return true
    }

    private func score(_ e: Event) -> Int { e.cats.filter { interests.contains($0) }.count }

    /// The onboarding answers "when" and "budget" order suggestions and hide nothing (DECISION_LOG 3).
    func preferenceScore(_ e: Event, _ s: EventSession) -> Int {
        var n = 0
        switch whenPref {
        case "today": n += max(0, DateKit.diff(s.date)) == 0 ? 1 : 0
        case "tomorrow": n += DateKit.diff(s.date) == 1 ? 1 : 0
        case "week": n += DateKit.diff(s.date) <= 6 - DateKit.weekdayIndex(DateKit.today) ? 1 : 0
        case "weekends": n += DateKit.weekdayIndex(s.date) >= 5 ? 1 : 0
        case "evenings": n += DateKit.weekdayIndex(s.date) < 5 && (s.start ?? "") >= "17:00" ? 1 : 0
        default: break
        }
        switch budgetPref {
        case "free": n += e.price.type == .free ? 1 : 0
        case let cap?: if let limit = Double(cap) { n += e.price.type == .free || (e.price.min ?? .infinity) <= limit ? 1 : 0 }
        default: break
        }
        return n
    }

    /// Interests first, then the onboarding answers, then the date. Scores are worked out once per event.
    private func best(_ list: [Event], _ f: Filters) -> [Event] {
        list.map { e -> (Event, Int, Int, EventSession) in
            let s = shownSession(e, f)
            return (e, score(e), preferenceScore(e, s), s)
        }
        .sorted { a, b in
            if a.1 != b.1 { return a.1 > b.1 }
            if a.2 != b.2 { return a.2 > b.2 }
            return sooner(a.3, b.3)
        }
        .map { $0.0 }
    }

    func soonestFirst(_ list: [Event], _ f: Filters) -> [Event] {
        list.sorted { sooner(shownSession($0, f), shownSession($1, f)) }
    }

    /// By day, then by start time; a run that began earlier counts from today.
    private func sooner(_ a: EventSession, _ b: EventSession) -> Bool {
        let today = DateKit.today
        let da = max(a.date, today), db = max(b.date, today)
        if da != db { return da < db }
        return (a.start ?? "99") < (b.start ?? "99")
    }

    /// Cards left to swipe: matching filters, not skipped, not saved, not cancelled.
    var deck: [Event] {
        var list = best(filtered(filters).filter { !seen.contains($0.id) && plans[$0.id] == nil }, filters)
        if let f = front, let i = list.firstIndex(where: { $0.id == f }), i > 0 {
            let e = list.remove(at: i)
            list.insert(e, at: 0)
        }
        return list
    }

    func count(_ f: Filters) -> Int { filtered(f).count }

    func exploreResults(sort: String) -> [Event] {
        let list = filtered(explore)
        switch sort {
        case "soon": return list.sorted { sooner(shownSession($0, explore), shownSession($1, explore)) }
        case "cheap":
            func cost(_ e: Event) -> Double { e.price.type == .unknown ? .infinity : (e.price.min ?? 0) }
            return list.sorted { cost($0) < cost($1) }
        default: return best(list, explore)
        }
    }

    func plannedEvents(_ filter: PlanStatus?) -> [Event] {
        events.filter { e in
            guard let p = plans[e.id] else { return false }
            return filter == nil || p.status == filter
        }.sorted { planDate($0) < planDate($1) }
    }

    /// "overlap" when both end times are known and intersect, "maybeOverlap" when starts are within 3 h. Never blocks.
    func conflictKey(_ e: Event) -> String? {
        guard plans[e.id]?.status == .going else { return nil }
        let a = planSession(e)
        guard a.precision == .exact, let aStart = a.start else { return nil }
        var result: String? = nil
        for other in events where other.id != e.id && plans[other.id]?.status == .going {
            let b = planSession(other)
            guard b.precision == .exact, let bStart = b.start, DateKit.key(a.date) == DateKit.key(b.date) else { continue }
            if let aEnd = a.end, let bEnd = b.end {
                // An end before the start is after midnight (22:00–03:00).
                let (a0, b0) = (DateKit.minutes(aStart), DateKit.minutes(bStart))
                let a1 = DateKit.minutes(aEnd) + (DateKit.minutes(aEnd) <= a0 ? 1440 : 0)
                let b1 = DateKit.minutes(bEnd) + (DateKit.minutes(bEnd) <= b0 ? 1440 : 0)
                if a0 < b1 && b0 < a1 { result = "overlap" }
            } else if abs(DateKit.minutes(aStart) - DateKit.minutes(bStart)) < 180 && result == nil {
                result = "maybeOverlap"
            }
        }
        return result
    }

    // MARK: Actions
    func showToast(_ text: String, symbol: String = "checkmark", undo: (() -> Void)? = nil) {
        let data = ToastData(text: text, symbol: symbol, undo: undo)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { toast = data }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_200_000_000)
            guard let self, self.toast?.id == data.id else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.toast = nil }
        }
    }

    func open(_ route: Route) {
        switch tab {
        case .discover: pathDiscover.append(route)
        case .explore: pathExplore.append(route)
        case .plans: pathPlans.append(route)
        case .profile: pathProfile.append(route)
        }
    }

    /// Starts the tear-off: the stub leaves the card and flies to the Mani plāni tab while the card exits.
    func launchStub(_ e: Event, from frame: CGRect) {
        Haptics.pattern("tear")
        flying = FlyingStub(event: e, from: frame)
    }

    /// Swipe result. Right saves as Interesē, left skips for this session.
    func swipe(_ e: Event, right: Bool, stubLaunched: Bool = false) {
        front = nil
        if right {
            plans[e.id] = Plan(status: .interested, sessionId: nil)
            history.append((e.id, true))
            if !stubLaunched { Haptics.impact(.medium) }
            showToast(t("toastSaved"), symbol: "heart.fill")
        } else {
            seen.insert(e.id)
            history.append((e.id, false))
            Haptics.impact(.soft, 0.5)
        }
        checkStickers()
    }

    func undoSwipe() {
        guard let last = history.popLast() else { return }
        if last.saved { plans[last.id] = nil } else { seen.remove(last.id) }
        front = last.id
        Haptics.impact(.light)
        showToast(t("toastUndone"), symbol: "arrow.uturn.backward")
    }

    func setInterested(_ e: Event) {
        if plans[e.id] != nil {
            showToast(t("toastAlready"))
            return
        }
        plans[e.id] = Plan(status: .interested, sessionId: nil)
        Haptics.pattern("stamp_interested")
        showToast(t("toastSaved"), symbol: "heart.fill") { [weak self] in
            self?.plans[e.id] = nil
        }
        checkStickers()
    }

    /// Requires a session for multi-session events; the caller shows the picker when this returns false.
    @discardableResult
    func setGoing(_ e: Event, session: String? = nil) -> Bool {
        let open = openSessions(e)
        if open.count > 1 && session == nil { return false }
        plans[e.id] = Plan(status: .going, sessionId: session ?? open[0].id)
        Haptics.pattern("going_double")
        slamCount += 1
        showToast(t("toastGoing"))
        checkStickers()
        return true
    }

    func backToInterested(_ e: Event) {
        plans[e.id] = Plan(status: .interested, sessionId: nil)
    }

    func removePlan(_ e: Event) {
        let previous = plans[e.id]
        plans[e.id] = nil
        showToast(t("toastRemoved"), symbol: "trash") { [weak self] in
            self?.plans[e.id] = previous
        }
    }

    func widenToNearby() {
        var next = filters.cities
        for c in filters.cities { for n in Demo.nearby[c] ?? [] { next.insert(n) } }
        filters.cities = next
        if deck.isEmpty { filters.cities = [] }
    }

    func resetPersonalisation() {
        seen = []
        history = []
    }

    func deleteAllData() {
        plans = [:]
        seen = []
        history = []
        stickers = []
        interests = []
        cities = []
        whenPref = nil
        budgetPref = nil
        notifications = notifications.mapValues { _ in false }
        notificationsAllowed = false
        duskMode = "auto"
        front = nil
        filters = Filters()
        explore = Filters()
        submissions = []
    }

    // MARK: Stickers — collectible, no streaks, nothing can be lost
    func checkStickers() {
        let saved = events.filter { plans[$0.id] != nil }
        var earned: Set<String> = []
        if saved.count >= 1 { earned.insert("first") }
        if plans.values.contains(where: { $0.status == .going }) { earned.insert("going") }
        if Set(saved.compactMap { $0.cats.first }).count >= 3 { earned.insert("explorer") }
        if Set(saved.map { $0.city }).count >= 2 { earned.insert("traveller") }
        if saved.contains(where: { isTonight($0) }) { earned.insert("night") }
        if saved.count >= 5 { earned.insert("full") }
        let fresh = earned.subtracting(stickers)
        guard !fresh.isEmpty else { return }
        stickers.formUnion(fresh)
        if let first = Sticker.all.first(where: { fresh.contains($0.id) }) {
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 1_400_000_000)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { self?.newSticker = first }
                self?.confettiCount += 1
                Haptics.notify(.success)
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                withAnimation(.easeOut(duration: 0.25)) { self?.newSticker = nil }
            }
        }
    }
}
