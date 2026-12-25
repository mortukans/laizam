import XCTest

/// Design review round 3: custom detail band, accessibility sizes.
final class Round3UITests: XCTestCase {

    override func setUp() { continueAfterFailure = true }

    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light"] + extra
        app.launch()
        return app
    }

    /// Drags the content up by about `points` without inertia, so the scroll offset is predictable.
    private func scroll(_ app: XCUIApplication, by points: CGFloat) {
        let h = app.frame.height
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78 - points / h))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.6)
    }

    func testDetailBand() {
        var app = launch(["-open", "e01"])
        Thread.sleep(forTimeInterval: 3)
        scroll(app, by: 250)
        Thread.sleep(forTimeInterval: 0.8)
        Shot.save(app, "R3_E01_band_halfway_250pt")
        app.terminate()

        app = launch(["-open", "e01"])
        Thread.sleep(forTimeInterval: 3)
        app.swipeUp()
        app.swipeUp()
        Thread.sleep(forTimeInterval: 1.2)
        Shot.save(app, "R3_E01c_band_title")
    }

    func testAccessibilitySizeAX3() {
        let ax3 = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        var app = launch(ax3)
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 1.5)
        Shot.save(app, "R3_C01_AX3")
        app.terminate()
        app = launch(ax3 + ["-open", "e01"])
        Thread.sleep(forTimeInterval: 3)
        Shot.save(app, "R3_E01_AX3")
    }
}

/// The live scraped feed: real posters (cropped a little) and the no-image illustration.
final class LiveFeedUITests: XCTestCase {
    func testLiveFeedScreens() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light", "-data", "feed"]
        app.launch()
        let skip = app.buttons["deck.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 6)
        for i in 0..<8 {
            Shot.save(app, "L0\(i)_feed_card")
            // The text of the real cards goes to the log; no invented DEMO event may appear.
            let texts = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS ' · '")).allElementsBoundByIndex.map(\.label)
            print("LIVE card \(i): \(texts.prefix(4))")
            XCTAssertFalse(texts.contains { $0.contains("DEMO") || $0.contains("Piemēra") })
            skip.tap()
            Thread.sleep(forTimeInterval: 2.5)
        }
        app.buttons["deck.details"].tap()
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(app.buttons["detail.route"].waitForExistence(timeout: 5))
        print("LIVE detail: \(app.staticTexts.allElementsBoundByIndex.map(\.label))")
        Shot.save(app, "L10_feed_detail_top")
        app.swipeUp(); app.swipeUp()
        Thread.sleep(forTimeInterval: 1)
        Shot.save(app, "L11_feed_detail_bottom")
        app.terminate()

        let ex = XCUIApplication()
        ex.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light", "-data", "feed", "-tab", "explore"]
        ex.launch()
        Thread.sleep(forTimeInterval: 8)
        Shot.save(ex, "L20_feed_izpetit")
        print("LIVE explore: \(ex.staticTexts.allElementsBoundByIndex.map(\.label).prefix(40))")
        ex.swipeUp()
        Thread.sleep(forTimeInterval: 2)
        Shot.save(ex, "L21_feed_izpetit_shelves")
    }
}

/// Run alone while CI screen-records the simulator (EJU stamp moment).
final class EJUVideoUITests: XCTestCase {
    func testGoingStampForVideo() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light", "-seed", "plans", "-open", "e08"]
        app.launch()
        let going = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Plānoju iet'")).firstMatch
        XCTAssertTrue(going.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 2)
        going.tap()
        Thread.sleep(forTimeInterval: 4)
    }
}
