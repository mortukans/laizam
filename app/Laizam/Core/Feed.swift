import Foundation

/// The nightly scraped feed (scraper/ → `feed` branch). Shape: scraper/src/lib/normalize.mjs.
enum Feed {
    static let url = URL(string: "https://raw.githubusercontent.com/mortukans/laizam/feed/events.json")!

    struct File: Decodable {
        let version: Int
        let generated_at: String
        let events: [Item]

        private enum Keys: String, CodingKey { case version, generated_at, events }

        /// One damaged record costs that record, not the whole list.
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            version = try c.decode(Int.self, forKey: .version)
            generated_at = try c.decode(String.self, forKey: .generated_at)
            events = try c.decode([Lossy].self, forKey: .events).compactMap(\.item)
        }
    }

    private struct Lossy: Decodable {
        let item: Item?
        init(from decoder: Decoder) throws { item = try? Item(from: decoder) }
    }

    struct Item: Decodable {
        struct Session: Decodable { let date: String; let until: String?; let start: String?; let end: String?; let precision: String }
        struct PriceDTO: Decodable { let type: String; let min: Double?; let max: Double? }
        struct Geo: Decodable { let lat: Double; let lon: Double }
        struct Image: Decodable { let url: String; let credit: String? }
        struct Source: Decodable { let id: String; let name: String; let url: String?; let verified_at: String? }

        let id: String
        let title: String
        let short: String?
        let description: String?
        let cats: [String]
        let city: String?
        let venue: String?
        let address: String?
        let geo: Geo?
        let sessions: [Session]
        let price: PriceDTO
        let status: String
        let kids: Bool?
        let organizer: String?
        let url: String?
        let ticketUrl: String?
        let image: Image?
        let source: Source
    }

    // MARK: Cache

    /// Kept in Application Support: iOS empties Caches when space is low, and without the saved
    /// feed the app would start blank when offline.
    private static var cacheURL: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("laizam-feed.json")
    }
    /// Where builds up to 2 kept it.
    private static var oldCacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("laizam-feed.json")
    }

    struct Loaded { let events: [Event]; let generatedAt: Date? }

    static func cached() -> Loaded? {
        guard let data = (try? Data(contentsOf: cacheURL)) ?? (try? Data(contentsOf: oldCacheURL)) else { return nil }
        return try? load(data)
    }

    /// Downloads the feed; on success it replaces the cache. Throws when offline or the file is bad.
    static func fetch() async throws -> Loaded {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let loaded = try load(data)
        guard !loaded.events.isEmpty else { throw URLError(.zeroByteResource) }   // never replace a good feed with nothing
        try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cacheURL, options: .atomic)
        // The feed can be downloaded again: keep it out of the user's iCloud backup.
        var saved = cacheURL
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? saved.setResourceValues(values)
        try? FileManager.default.removeItem(at: oldCacheURL)
        return loaded
    }

    static func decode(_ data: Data) throws -> [Event] { try load(data).events }

    static func load(_ data: Data) throws -> Loaded {
        let file = try JSONDecoder().decode(File.self, from: data)
        return Loaded(events: grouped(file.events.compactMap(event)), generatedAt: parseDate(file.generated_at))
    }

    // MARK: Performances

    /// The feed lists every performance as its own record. The app shows one ticket per show with
    /// several sessions (HANDOFF §3), otherwise one play fills the deck 26 times. Only scheduled
    /// records are joined; a cancelled or moved performance stays visible on its own.
    static func grouped(_ items: [Event]) -> [Event] {
        var order: [String] = []
        var groups: [String: [Event]] = [:]
        for e in items {
            let key = e.status == .scheduled && !e.venue.isEmpty ? groupId(e) : e.id
            if groups[key] == nil { order.append(key) }
            groups[key, default: []].append(e)
        }
        return order.compactMap { key in groups[key].map { join($0, id: key) } }
    }

    private static func groupId(_ e: Event) -> String {
        [e.title, e.venue, e.city].map {
            $0.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
                .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: " ")
        }.joined(separator: "|")
    }

    private static func join(_ list: [Event], id: String) -> Event {
        let first = list[0]
        let sessions = list.flatMap(\.sessions).sorted { ($0.date, $0.start ?? "") < ($1.date, $1.start ?? "") }
        func pick(_ get: (Event) -> String) -> String { list.first { !get($0).isEmpty }.map(get) ?? "" }
        return Event(
            id: id, title: first.title, short: pick(\.short), desc: pick(\.desc), cats: first.cats, sub: first.sub,
            city: first.city, venue: first.venue, addr: pick(\.addr), hasGeo: list.contains(where: \.hasGeo), sessions: sessions,
            price: joinPrices(list.map(\.price)), status: first.status, wasDate: first.wasDate, age: first.age,
            kids: list.contains(where: \.kids), outdoor: first.outdoor, limited: first.limited, org: pick(\.org),
            verifiedDaysAgo: first.verifiedDaysAgo, poster: first.poster, portrait: first.portrait,
            bg: first.bg, fg: first.fg, accent: first.accent,
            ticketURL: list.lazy.compactMap(\.ticketURL).first, sourceURL: list.lazy.compactMap(\.sourceURL).first,
            imageURL: list.lazy.compactMap(\.imageURL).first,
            lat: list.first(where: \.hasGeo)?.lat, lon: list.first(where: \.hasGeo)?.lon,
            sourceName: first.sourceName, verifiedAt: first.verifiedAt)
    }

    private static func joinPrices(_ prices: [Price]) -> Price {
        guard let first = prices.first else { return Price(type: .unknown, min: nil, max: nil) }
        if prices.allSatisfy({ $0 == first }) { return first }
        let paid = prices.filter { $0.min != nil }
        guard let low = paid.compactMap(\.min).min(), let high = paid.compactMap({ $0.max ?? $0.min }).max() else {
            return prices.first { $0.type != .unknown } ?? first
        }
        return high > low ? Price(type: .range, min: low, max: high) : Price(type: .fixed, min: low, max: nil)
    }

    // MARK: Mapping

    private static let day: DateFormatter = {
        let f = DateFormatter()
        f.calendar = DateKit.calendar
        f.timeZone = DateKit.calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let iso = ISO8601DateFormatter()

    private static func parseDate(_ s: String) -> Date? { iso.date(from: s) ?? ISO8601DateFormatter.withFraction.date(from: s) }

    /// Poster-free events get a colour from their main category (used by the illustration,
    /// the card fill, the wallet ticket and the share image).
    static let categoryColors: [String: (bg: String, fg: String, accent: String)] = [
        "music": ("#2E1F7A", "#FFF7EC", "#7C5CFF"), "theatre": ("#8E1B2E", "#FFF7EC", "#FF5A6E"),
        "comedy": ("#FFD23F", "#1A1333", "#FFB000"), "art": ("#12355B", "#FFF7EC", "#3FA7FF"),
        "cinema": ("#1A1333", "#FFD23F", "#FF5A1F"), "festival": ("#FF5A1F", "#1A1333", "#FF5A1F"),
        "party": ("#3A0F5C", "#FFD23F", "#C04BFF"), "market": ("#0F5A43", "#FFF7EC", "#2FD39A"),
        "family": ("#FFB4C8", "#1A1333", "#FF6F9C"), "sport": ("#0E4D3A", "#FFF7EC", "#22C27A"),
        "nature": ("#2F5D1E", "#FFF7EC", "#7BC74D"), "food": ("#7A3B12", "#FFF7EC", "#FF8A3D"),
        "workshop": ("#FFE9D6", "#1A1333", "#FF5A1F"), "biz": ("#203040", "#FFF7EC", "#5DA9E9"),
        "other": ("#5B3DF5", "#FFFFFF", "#9C8BFF"),
    ]

    static func event(_ i: Item) -> Event? {
        let sessions: [EventSession] = i.sessions.enumerated().compactMap { n, s in
            guard let date = day.date(from: s.date) else { return nil }
            let precision: TimePrecision = s.precision == "exact" && s.start != nil ? .exact : .dateOnly
            // The record's own id survives the nightly renewal; a position ("s1") does not.
            return EventSession(id: n == 0 ? i.id : "\(i.id)-\(n + 1)", date: date, until: s.until.flatMap { day.date(from: $0) },
                                start: s.start, end: s.end, precision: precision,
                                ticketURL: (i.ticketUrl ?? i.url).flatMap(URL.init(string:)))
        }
        guard !sessions.isEmpty else { return nil }
        let priceType: PriceType = ["free": .free, "fixed": .fixed, "from": .from, "range": .range][i.price.type] ?? .unknown
        let status: EventStatus = ["cancelled": .cancelled, "postponed": .postponed][i.status] ?? .scheduled
        let colors = categoryColors[i.cats.first ?? "other"] ?? categoryColors["other"]!
        let verified = i.source.verified_at.flatMap(parseDate)
        let desc = i.description ?? ""
        return Event(
            id: i.id, title: i.title,
            short: i.short ?? String(desc.prefix(140)), desc: desc,
            cats: i.cats.isEmpty ? ["other"] : i.cats, sub: nil,
            city: i.city ?? "", venue: i.venue ?? "", addr: i.address ?? "",
            hasGeo: i.geo != nil, sessions: sessions,
            price: Price(type: priceType, min: i.price.min, max: i.price.max),
            status: status, wasDate: nil, age: nil,
            kids: i.kids ?? i.cats.contains("family"), outdoor: i.cats.contains("nature"), limited: false,
            org: i.organizer ?? i.source.name,
            verifiedDaysAgo: verified.map { max(0, -DateKit.diff($0)) },
            poster: "", portrait: false, bg: colors.bg, fg: colors.fg, accent: colors.accent,
            ticketURL: (i.ticketUrl ?? i.url).flatMap(URL.init(string:)),
            sourceURL: (i.source.url ?? i.url).flatMap(URL.init(string:)),
            imageURL: i.image.flatMap { URL(string: $0.url) },
            lat: i.geo?.lat, lon: i.geo?.lon,
            sourceName: i.source.name, verifiedAt: verified)
    }
}

extension ISO8601DateFormatter {
    static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}
