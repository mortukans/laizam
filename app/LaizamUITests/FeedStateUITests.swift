import XCTest

/// Offline, old and first-load states, New Year's Eve, calendar export, directions and very large text.
final class FeedStateUITests: XCTestCase {

    override func setUp() { continueAfterFailure = true }

    private func launch(_ extra: [String], lang: String = "lv", scheme: String = "light") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", lang, "-scheme", scheme] + extra
        app.launch()
        return app
    }

    func testOfflineStates() {
        var app = launch(["-net", "off"])
        XCTAssertTrue(app.buttons["Mēģināt vēlreiz"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["deck.interested"].exists)
        Shot.save(app, "C17_offline_no_saved_feed")
        app.terminate()

        app = launch(["-net", "stale"])
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["feed.offline"].exists)
        Shot.save(app, "C17b_offline_saved_feed")
        app.terminate()

        app = launch(["-net", "loading"], scheme: "dark")
        Thread.sleep(forTimeInterval: 3)
        XCTAssertFalse(app.buttons["deck.interested"].exists)
        Shot.save(app, "C16_first_load_dark")
    }

    func testCalendarEditorOpensWithTheEvent() {
        let app = launch(["-seed", "plans", "-open", "e01", "-now", "2026-12-31T12:00"])
        let change = app.buttons["Mainīt"].firstMatch
        XCTAssertTrue(change.waitForExistence(timeout: 20))
        change.tap()
        let add = app.buttons["Pievienot kalendāram"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 0.8)
        add.tap()
        let confirm = app.buttons["calendar.add"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        Shot.save(app, "F12_calendar_preview")
        confirm.tap()
        Thread.sleep(forTimeInterval: 4)
        Shot.save(app, "F12b_calendar_editor")
        XCTAssertFalse(app.staticTexts["Pievienots kalendāram"].exists, "nothing is saved until the user saves it")
    }

    func testCalendarEntryIsSaved() {
        let app = launch(["-seed", "plans", "-open", "e01"])
        let change = app.buttons["Mainīt"].firstMatch
        XCTAssertTrue(change.waitForExistence(timeout: 20))
        change.tap()
        let add = app.buttons["Pievienot kalendāram"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 8))
        Thread.sleep(forTimeInterval: 0.8)
        add.tap()
        let confirm = app.buttons["calendar.add"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 8))
        confirm.tap()
        Thread.sleep(forTimeInterval: 4)
        // Apple's own form: its button follows the language of the phone.
        let save = app.navigationBars.buttons.matching(NSPredicate(format: "label IN %@", ["Add", "Done", "Pievienot", "Gatavs"])).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        XCTAssertTrue(app.staticTexts["Pievienots kalendāram"].waitForExistence(timeout: 10))
        Shot.save(app, "F12c_calendar_saved")
    }

    func testRouteOpensAppleMaps() {
        let app = launch(["-open", "e12"])
        let route = app.buttons["detail.route"]
        XCTAssertTrue(route.waitForExistence(timeout: 20))
        if !route.isHittable { app.swipeUp() }
        route.tap()
        XCTAssertTrue(XCUIApplication(bundleIdentifier: "com.apple.Maps").wait(for: .runningForeground, timeout: 30))
    }

    func testNewYearPlansAndRoute() {
        var app = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "calendar", "-now", "2026-12-31T21:30"])
        XCTAssertTrue(app.staticTexts["Decembris 2026"].waitForExistence(timeout: 20))
        app.buttons["Turpināt"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Janvāris 2027"].waitForExistence(timeout: 5))
        Shot.save(app, "F01_plans_january")
        app.terminate()

        app = launch(["-open", "e12"])
        let route = app.buttons["detail.route"]
        XCTAssertTrue(route.waitForExistence(timeout: 20), "an address without coordinates still gets directions")
        Shot.save(app, "E07_detail_no_coordinates")
    }

    func testVeryLargeText() {
        let size = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        for (name, args) in [("J03_AX3_explore", ["-tab", "explore"]), ("J03_AX3_plans", ["-seed", "plans", "-tab", "plans", "-plansMode", "list"]),
                             ("J03_AX3_calendar", ["-seed", "plans", "-tab", "plans", "-plansMode", "calendar"]),
                             ("J03_AX3_wallet", ["-seed", "plans", "-tab", "plans", "-plansMode", "wallet"]),
                             ("J03_AX3_profile", ["-tab", "profile"]), ("J03_AX3_offline", ["-net", "off"])] {
            let app = launch(size + args)
            Thread.sleep(forTimeInterval: 3)
            Shot.save(app, name)
            app.terminate()
        }
    }
}
