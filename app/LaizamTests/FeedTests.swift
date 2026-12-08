import XCTest
@testable import Laizam

final class FeedTests: XCTestCase {

    func testCropRule() {
        let square = CGSize(width: 300, height: 300)
        XCTAssertTrue(PosterFit.fits(image: CGSize(width: 1000, height: 1000), frame: square))
        XCTAssertTrue(PosterFit.fits(image: CGSize(width: 1200, height: 900), frame: square))     // 4:3 → 75 % kept
        XCTAssertFalse(PosterFit.fits(image: CGSize(width: 1920, height: 1080), frame: square))   // 16:9 → 56 %
        XCTAssertFalse(PosterFit.fits(image: CGSize(width: 403, height: 570), frame: CGSize(width: 360, height: 220)))
        XCTAssertFalse(PosterFit.fits(image: .zero, frame: square))
    }

    private let sample = """
    {"version":1,"generated_at":"2026-12-09T03:20:00.000Z","count":2,"events":[
     {"id":"a1","title":"Koncerts","short":null,"description":"Garš apraksts","cats":["music"],"city":"riga",
      "venue":"Art Ambar","address":"Alksnāja iela 7","geo":{"lat":56.94,"lon":24.11},
      "sessions":[{"date":"2026-12-20","until":null,"start":"19:00","end":null,"precision":"exact"}],
      "price":{"type":"fixed","min":12.5,"max":null},"status":"scheduled","kids":false,"organizer":null,
      "url":"https://ticketshop.lv/lv/events/1","ticketUrl":"https://ticketshop.lv/lv/events/1/tickets",
      "image":{"url":"https://cdn.example/p.webp","credit":"Ticketshop","usage_rights_verified":false},
      "source":{"id":"ticketshop","name":"Ticketshop","url":"https://ticketshop.lv/lv/events/1","verified_at":"2026-12-09T03:20:00.000Z"},
      "also":[],"lang":"lv"},
     {"id":"b2","title":"Izstāde","short":null,"description":null,"cats":[],"city":null,"venue":null,"address":null,"geo":null,
      "sessions":[{"date":"2026-12-10","until":"2027-01-07","start":null,"end":null,"precision":"date_only"}],
      "price":{"type":"unknown","min":null,"max":null},"status":"cancelled","organizer":null,"url":null,"ticketUrl":null,"image":null,
      "source":{"id":"visitjurmala","name":"Visit Jūrmala","url":null,"verified_at":null}}
    ]}
    """

    @MainActor
    func testFeedMapping() throws {
        let events = try Feed.decode(Data(sample.utf8))
        XCTAssertEqual(events.count, 2)
        let a = events[0]
        XCTAssertFalse(a.isDemo)
        XCTAssertEqual(a.price.min, 12.5)
        XCTAssertEqual(a.sessions[0].precision, .exact)
        XCTAssertEqual(a.lat, 56.94)
        XCTAssertEqual(a.imageURL?.host(), "cdn.example")
        XCTAssertEqual(a.ticketURL?.path(), "/lv/events/1/tickets")
        XCTAssertEqual(a.org, "Ticketshop")

        let b = events[1]
        XCTAssertEqual(b.cats, ["other"])
        XCTAssertEqual(b.status, .cancelled)
        XCTAssertEqual(b.price.type, .unknown)
        XCTAssertEqual(b.sessions[0].precision, .dateOnly)
        XCTAssertNotNil(b.sessions[0].until)
        XCTAssertNil(b.imageURL)

        let app = AppState()
        app.lang = "lv"
        XCTAssertEqual(app.priceText(a), "12,50 €")
        XCTAssertEqual(app.placeLine(a), "Art Ambar · Rīga")
        XCTAssertEqual(app.placeLine(b), app.t("allLatvia"))
        app.lang = "en"
        XCTAssertEqual(app.priceText(a), "12.50 €")
    }
}
