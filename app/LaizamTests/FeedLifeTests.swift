import XCTest
@testable import Laizam

/// What happens to the list and to saved plans as the nightly feed changes and days pass.
@MainActor
final class FeedLifeTests: XCTestCase {

    override func setUp() async throws { clock("2026-12-31T18:00") }
    override func tearDown() async throws { DateKit.now = { Date() } }

    private func date(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Europe/Riga")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm"
        return f.date(from: s)!
    }

    private func clock(_ s: String) {
        let d = date(s)
        DateKit.now = { d }
    }

    private func item(_ id: String, _ title: String, _ day: String, _ start: String? = "19:00", end: String? = nil, until: String? = nil,
                      venue: String = "Dailes teātris", status: String = "scheduled", price: String = #"{"type":"range","min":18,"max":43}"#,
                      address: String = "Brīvības iela 75, Rīga", geo: String = "null") -> String {
        func q(_ s: String?) -> String { s.map { "\"\($0)\"" } ?? "null" }
        return """
        {"id":"\(id)","title":"\(title)","short":null,"description":null,"cats":["theatre"],"city":"riga","venue":"\(venue)",
         "address":"\(address)","geo":\(geo),
         "sessions":[{"date":"\(day)","until":\(q(until)),"start":\(q(start)),"end":\(q(end)),"precision":"\(start == nil ? "date_only" : "exact")"}],
         "price":\(price),"status":"\(status)","kids":false,"organizer":null,"url":"https://t.lv/\(id)","ticketUrl":"https://t.lv/\(id)/buy","image":null,
         "source":{"id":"dailesteatris","name":"Dailes teātris","url":"https://t.lv/\(id)","verified_at":"2026-12-31T01:00:00.000Z"}}
        """
    }

    private func feed(_ items: [String]) throws -> [Event] {
        try Feed.decode(Data("{\"version\":1,\"generated_at\":\"2026-12-31T01:00:00.000Z\",\"events\":[\(items.joined(separator: ","))]}".utf8))
    }

    private func emptyApp() -> AppState {
        let app = AppState()
        app.events = []
        app.feedState = .live
        app.filters = Filters()
        return app
    }

    // MARK: One ticket per show

    func testPerformancesOfOneShowBecomeSessions() throws {
        let events = try feed([
            item("aaaaaaaa01", "ROTKHO", "2027-01-05"), item("aaaaaaaa02", "Cits", "2027-01-05"),
            item("aaaaaaaa03", "Rotkho", "2027-01-09", "12:30", price: #"{"type":"fixed","min":15,"max":null}"#),
            item("aaaaaaaa04", "ROTKHO", "2027-01-09", "19:00"),
            item("aaaaaaaa05", "ROTKHO", "2027-01-12", status: "cancelled"),
            item("aaaaaaaa06", "ROTKHO", "2027-01-05", venue: "VEF"),
        ])
        XCTAssertEqual(events.count, 4)
        let show = events[0]
        XCTAssertEqual(show.sessions.map(\.id), ["aaaaaaaa01", "aaaaaaaa03", "aaaaaaaa04"])
        XCTAssertEqual(show.price, Price(type: .range, min: 15, max: 43))
        XCTAssertEqual(show.sessions[1].ticketURL?.absoluteString, "https://t.lv/aaaaaaaa03/buy")
        XCTAssertEqual(events.first { $0.status == .cancelled }?.sessions.count, 1)
    }

    func testCardShowsThePerformanceThatFitsTheFilter() throws {
        let app = emptyApp()
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-01"), item("aaaaaaaa02", "ROTKHO", "2027-01-02")]))
        var f = Filters()
        f.when = .weekend                                     // Sat 2 – Sun 3 January
        XCTAssertEqual(app.filtered(f).count, 1)
        XCTAssertEqual(app.shownSession(app.events[0], f).id, "aaaaaaaa02")
        XCTAssertEqual(app.shownSession(app.events[0], Filters()).id, "aaaaaaaa01")
    }

    // MARK: Past events and New Year

    func testFinishedEventsLeaveTheDeck() throws {
        let app = emptyApp()
        app.adopt(try feed([
            item("aaaaaaaa01", "Vakar", "2026-12-30"), item("aaaaaaaa02", "Rīta izrāde", "2026-12-31", "11:00"),
            item("aaaaaaaa03", "Beidzies", "2026-12-31", "16:00", end: "17:30"), item("aaaaaaaa04", "Tagad", "2026-12-31", "17:00"),
            item("aaaaaaaa05", "Balle", "2026-12-31", "22:00", end: "03:00"), item("aaaaaaaa06", "Izstāde", "2026-11-01", nil, until: "2026-12-31"),
        ]))
        XCTAssertEqual(Set(app.deck.map(\.title)), ["Tagad", "Balle", "Izstāde"])
    }

    func testDatesOverNewYear() throws {
        let app = emptyApp()
        app.lang = "lv"
        app.adopt(try feed([
            item("aaaaaaaa01", "Balle", "2026-12-31", "22:00", end: "03:00"), item("aaaaaaaa02", "Rīts", "2027-01-01", "11:00"),
            item("aaaaaaaa03", "Izstāde", "2026-12-20", nil, until: "2027-01-10"), item("aaaaaaaa04", "Tālu", "2028-06-03"),
        ]))
        func event(_ t: String) -> Event { app.events.first { $0.title == t }! }
        XCTAssertEqual(app.dateLine(event("Balle").sessions[0]), "Šodien")
        XCTAssertEqual(app.timeLine(event("Balle").sessions[0]), "22:00–03:00")
        XCTAssertEqual(app.dateLine(event("Rīts").sessions[0]), "Rīt")
        XCTAssertEqual(app.dateLine(event("Izstāde").sessions[0]), "20. dec. – 10. janv.")
        XCTAssertEqual(app.longDate(date("2027-01-05T12:00")), "Otrdien, 5. janvārī")
        XCTAssertEqual(app.longDate(event("Tālu").sessions[0].date), "Sestdien, 2028. gada 3. jūnijā")
        app.lang = "en"
        XCTAssertTrue(app.longDate(event("Tālu").sessions[0].date).contains("2028"))
        var f = Filters()
        f.when = .tomorrow
        XCTAssertEqual(Set(app.filtered(f).map(\.title)), ["Rīts", "Izstāde"])
        f.when = .weekend
        XCTAssertEqual(app.range(f)?.0, DateKit.day(2))
        f.when = .month                                       // ends today, on 31 December
        XCTAssertEqual(app.range(f)?.1, DateKit.today)
    }

    func testOverlapAfterMidnight() throws {
        let app = emptyApp()
        app.adopt(try feed([item("aaaaaaaa01", "Balle", "2026-12-31", "22:00", end: "03:00"), item("aaaaaaaa02", "Šovs", "2026-12-31", "23:00", end: "23:45")]))
        app.events.forEach { app.setGoing($0) }
        XCTAssertEqual(app.conflictKey(app.events[0]), "overlap")
    }

    func testOnboardingAnswersOrderTheDeckAndHideNothing() throws {
        let app = emptyApp()
        app.adopt(try feed([
            item("aaaaaaaa01", "Dārgais", "2027-01-01"),
            item("aaaaaaaa02", "Sestdiena", "2027-01-02", price: #"{"type":"fixed","min":8,"max":null}"#),
            item("aaaaaaaa03", "Pirmdiena", "2027-01-04", price: #"{"type":"free","min":null,"max":null}"#),
        ]))
        app.front = nil
        XCTAssertEqual(app.deck.map(\.title), ["Dārgais", "Sestdiena", "Pirmdiena"])
        app.whenPref = "weekends"
        app.budgetPref = "10"
        XCTAssertEqual(app.deck.map(\.title), ["Sestdiena", "Pirmdiena", "Dārgais"])
    }

    // MARK: Plans

    func testPlanSurvivesWhenTheEventLeavesTheFeed() throws {
        let app = emptyApp()
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05"), item("aaaaaaaa02", "Cits", "2027-01-05")]))
        app.setGoing(app.events[0])
        app.adopt(try feed([item("aaaaaaaa02", "Cits", "2027-01-05")]))      // the source broke tonight
        XCTAssertEqual(app.plannedEvents(.going).map(\.title), ["ROTKHO"])
        clock("2027-01-06T09:00")
        app.adopt(try feed([item("aaaaaaaa02", "Cits", "2027-01-15")]))
        XCTAssertTrue(app.plans.isEmpty, "a finished event leaves Mani plāni")
    }

    func testPlansOfBuild2FollowTheirEvent() throws {
        let app = emptyApp()
        app.plans = ["aaaaaaaa01": Plan(status: .interested, sessionId: nil), "aaaaaaaa03": Plan(status: .going, sessionId: "s1")]
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05"), item("aaaaaaaa02", "ROTKHO", "2027-01-09"), item("aaaaaaaa03", "Cits", "2027-01-05")]))
        XCTAssertEqual(app.plannedEvents(.interested).map(\.title), ["ROTKHO"])
        let going = try XCTUnwrap(app.plannedEvents(.going).first)
        XCTAssertEqual(app.plans[going.id]?.sessionId, "aaaaaaaa03")
    }

    func testCancelledPerformanceReachesThePlan() throws {
        let app = emptyApp()
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05"), item("aaaaaaaa02", "ROTKHO", "2027-01-09")]))
        app.setGoing(app.events[0], session: "aaaaaaaa02")
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05"), item("aaaaaaaa02", "ROTKHO", "2027-01-09", status: "cancelled")]))
        XCTAssertEqual(app.plannedEvents(.going).first?.status, .cancelled)
    }

    func testMovedSinglePerformanceKeepsThePlanOnTheNewDate() throws {
        let app = emptyApp()
        app.adopt(try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05")]))
        app.setGoing(app.events[0])
        app.adopt(try feed([item("aaaaaaaa09", "ROTKHO", "2027-01-20")]))
        XCTAssertEqual(app.planSession(app.plannedEvents(.going)[0]).id, "aaaaaaaa09")
    }

    func testSavedPlanCarriesItsEventAndSurvivesABadCopy() throws {
        let event = try feed([item("aaaaaaaa01", "ROTKHO", "2027-01-05")])[0]
        let data = try JSONEncoder().encode(SavedState.SavedPlan(going: true, sessionId: "aaaaaaaa01", event: event))
        let back = try JSONDecoder().decode(SavedState.SavedPlan.self, from: data)
        XCTAssertEqual(back.event?.title, "ROTKHO")
        XCTAssertEqual(back.event?.sessions, event.sessions)
        let old = try JSONDecoder().decode(SavedState.SavedPlan.self, from: Data(#"{"going":true,"sessionId":"s1"}"#.utf8))
        XCTAssertNil(old.event)
        let broken = try JSONDecoder().decode(SavedState.SavedPlan.self, from: Data(#"{"going":true,"event":{"id":5}}"#.utf8))
        XCTAssertTrue(broken.going)
        XCTAssertNil(broken.event)
    }

    // MARK: Old feed

    func testOldFeedIsNamed() {
        let app = emptyApp()
        app.feedDate = date("2026-12-30T05:00")
        XCTAssertNil(app.staleFeedDate)
        app.feedDate = date("2026-12-28T05:00")
        XCTAssertNotNil(app.staleFeedDate)
    }

    // MARK: Calendar and Maps

    func testCalendarEntryOverNewYearAndUnknownTime() throws {
        let events = try feed([item("aaaaaaaa01", "Balle", "2026-12-31", "22:00", end: "03:00"), item("aaaaaaaa02", "Koncerts", "2027-01-02"),
                               item("aaaaaaaa03", "Izstāde", "2026-12-01", nil, until: "2027-01-10")])
        func entry(_ i: Int) -> CalendarEntry { CalendarEntry(event: events[i], session: events[i].sessions[0], place: "", unknownTime: "Laiks nav norādīts") }
        XCTAssertEqual(entry(0).start, date("2026-12-31T22:00"))
        XCTAssertEqual(entry(0).end, date("2027-01-01T03:00"))
        XCTAssertEqual(entry(1).end, date("2027-01-02T21:00"))
        XCTAssertEqual(entry(2).start, date("2026-12-31T09:00"))
        XCTAssertEqual(entry(2).title, "Izstāde (laiks nav norādīts)")
    }

    func testDirections() throws {
        let events = try feed([
            item("aaaaaaaa01", "A", "2027-01-05", geo: #"{"lat":56.9602096,"lon":24.1310331}"#),
            item("aaaaaaaa02", "B", "2027-01-05", venue: "Bārs R&B #1", address: "Jomas iela"),
            item("aaaaaaaa03", "C", "2027-01-05", venue: "", address: ""),
        ])
        XCTAssertEqual(Directions.url(events[0], city: "Rīga")?.absoluteString, "https://maps.apple.com/?daddr=56.9602096,24.1310331")
        let b = try XCTUnwrap(Directions.url(events[1], city: "Jūrmala"))
        XCTAssertEqual(URLComponents(url: b, resolvingAgainstBaseURL: false)?.queryItems, [URLQueryItem(name: "daddr", value: "Bārs R&B #1, Jomas iela, Jūrmala, Latvija")])
        XCTAssertNil(Directions.url(events[2], city: "Rīga"))
    }

    func testLatvianPlural() {
        let app = emptyApp()
        app.lang = "lv"
        XCTAssertEqual(app.sessionsText(3), "3 seansi")
        XCTAssertEqual(app.sessionsText(21), "21 seanss")
        XCTAssertEqual(app.sessionsText(11), "11 seansi")
    }
}
