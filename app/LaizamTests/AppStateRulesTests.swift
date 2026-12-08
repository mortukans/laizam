import XCTest
@testable import Laizam

/// Data rules from design/docs/HANDOFF.md §3, checked against the DEMO events.
@MainActor
final class AppStateRulesTests: XCTestCase {

    func testSearchFoldsDiacriticsAndZS() {
        let app = AppState()
        app.explore = Filters(query: "dzess")          // "Džeza vakars"
        XCTAssertTrue(app.exploreResults(sort: "best").contains { $0.id == "e01" })
        app.explore = Filters(query: "GAUJAS")
        XCTAssertTrue(app.exploreResults(sort: "best").contains { $0.id == "e04" })
    }

    func testCancelledNeverInDeck() {
        let app = AppState()
        app.filters = Filters()
        XCTAssertFalse(app.deck.contains { $0.status == .cancelled })
    }

    func testFreeIsStrictAndUnknownPriceNeedsCheckbox() {
        let app = AppState()
        var f = Filters()
        f.price = .free
        XCTAssertTrue(app.events.filter { app.matches($0, f) }.allSatisfy { $0.price.type == .free })

        f.price = .upTo(20)
        f.includeUnknownPrice = false
        XCTAssertFalse(app.events.filter { app.matches($0, f) }.contains { $0.price.type == .unknown })
        f.includeUnknownPrice = true
        XCTAssertTrue(app.events.filter { app.matches($0, f) }.contains { $0.price.type == .unknown })
    }

    func testUnknownTimeIsNeverAllDay() {
        let app = AppState()
        let tba = app.event("e12")!
        XCTAssertNil(app.timeLine(tba.sessions[0]))
        XCTAssertEqual(app.priceText(app.event("e11")!), app.t("priceUnknown"))
    }

    func testSwipeRightSavesAndUndoRestoresToTop() {
        let app = AppState()
        app.filters = Filters()
        let top = app.deck[0]
        app.swipe(top, right: true)
        XCTAssertEqual(app.plans[top.id]?.status, .interested)
        XCTAssertFalse(app.deck.contains(top))
        app.undoSwipe()
        XCTAssertNil(app.plans[top.id])
        XCTAssertEqual(app.deck.first?.id, top.id)
    }

    func testGoingNeedsSessionWhenSeveral() {
        let app = AppState()
        let multi = app.event("e03")!
        XCTAssertGreaterThan(multi.sessions.count, 1)
        XCTAssertFalse(app.setGoing(multi))
        XCTAssertNil(app.plans[multi.id])
        XCTAssertTrue(app.setGoing(multi, session: multi.sessions[1].id))
        XCTAssertEqual(app.plans[multi.id]?.sessionId, multi.sessions[1].id)
    }

    func testOverlapWarningBetweenTwoGoingEventsTonight() {
        let app = AppState()
        app.plans = ["e01": Plan(status: .going, sessionId: "s1"), "e07": Plan(status: .going, sessionId: "s1")]
        // 20:00 and 19:30, no end times → "maybe" overlap; never blocks
        XCTAssertEqual(app.conflictKey(app.event("e01")!), "maybeOverlap")
    }

    func testEveryCopyKeyHasThreeLanguages() {
        for (key, row) in COPY {
            XCTAssertEqual(row.count, 3, "copy key \(key)")
            XCTAssertFalse(row.contains { $0.isEmpty }, "empty string for \(key)")
        }
    }
}
