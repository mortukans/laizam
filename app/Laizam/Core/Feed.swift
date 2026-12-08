import Foundation

/// The nightly scraped feed (scraper/ → `feed` branch). Shape: scraper/src/lib/normalize.mjs.
enum Feed {
    static let url = URL(string: "https://raw.githubusercontent.com/mortukans/laizam/feed/events.json")!

    struct File: Decodable {
        let version: Int
        let generated_at: String
        let events: [Item]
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

    private static var cacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("laizam-feed.json")
    }

    static func cached() -> [Event]? {
        guard let data = try? Data(contentsOf: cacheURL) else { return nil }
        return try? decode(data)
    }

    /// Downloads the feed; on success it replaces the cache. Throws when offline or the file is bad.
    static func fetch() async throws -> [Event] {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let events = try decode(data)
        try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cacheURL, options: .atomic)
        return events
    }

    static func decode(_ data: Data) throws -> [Event] {
        let file = try JSONDecoder().decode(File.self, from: data)
        return file.events.compactMap(event)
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
            return EventSession(id: "s\(n + 1)", date: date, until: s.until.flatMap { day.date(from: $0) },
                                start: s.start, end: s.end, precision: precision)
        }
        guard !sessions.isEmpty else { return nil }
        let priceType: PriceType = ["free": .free, "fixed": .fixed, "from": .from, "range": .range][i.price.type] ?? .unknown
        let status: EventStatus = ["cancelled": .cancelled, "postponed": .postponed][i.status] ?? .scheduled
        let colors = categoryColors[i.cats.first ?? "other"] ?? categoryColors["other"]!
        let verified = i.source.verified_at.flatMap { iso.date(from: $0) ?? ISO8601DateFormatter.withFraction.date(from: $0) }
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
            sourceName: i.source.name)
    }
}

extension ISO8601DateFormatter {
    static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}
