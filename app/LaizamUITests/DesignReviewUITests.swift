import XCTest

/// Walks every main screen and state and saves a real simulator screenshot of each, named by the
/// design inventory code (design/docs/SCREEN_INVENTORY.md) so the designer can match them 1:1.
/// Launch arguments are documented in app/Laizam/Core/LaunchConfig.swift.
final class DesignReviewUITests: XCTestCase {

    override func setUp() { continueAfterFailure = true }

    private func launch(_ extra: [String] = [], lang: String = "lv", scheme: String = "light") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", lang, "-scheme", scheme] + extra
        app.launch()
        return app
    }

    private func settle(_ seconds: Double = 1.2) { Thread.sleep(forTimeInterval: seconds) }

    private func tap(_ el: XCUIElement, _ timeout: TimeInterval = 8) {
        if el.waitForExistence(timeout: timeout) { el.tap() } else { XCTFail("missing \(el)") }
    }

    // MARK: B — onboarding (7 steps)

    func testB_Onboarding() {
        let app = launch(["-onboarded", "NO"])
        let primary = app.buttons["ob.primary"]
        XCTAssertTrue(primary.waitForExistence(timeout: 15))
        settle(1.5)
        let steps = ["B02_onboarding_welcome", "B03_onboarding_language", "B04_onboarding_places",
                     "B05_onboarding_interests", "B08_onboarding_when_budget", "B10_onboarding_ready",
                     "B11_onboarding_account"]
        for (i, name) in steps.enumerated() {
            if i == 3 {   // pick two interests so the counter on the button shows
                let tiles = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Mūzika' OR label CONTAINS[c] 'Teātris'"))
                for j in 0..<min(2, tiles.count) { tiles.element(boundBy: j).tap() }
                settle(0.5)
            }
            Shot.save(app, name)
            tap(primary)
            settle()
        }
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 10))
        settle(1.5)
        Shot.save(app, "C01_atklat_after_onboarding")
    }

    // MARK: C — Atklāt deck

    func testC_DeckAndActions() {
        let app = launch()
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "C01_atklat_deck")

        app.buttons["deck.interested"].tap()
        settle(0.35)
        Shot.save(app, "C05_interese_stub_flying")
        settle(1.2)
        Shot.save(app, "C05b_interese_toast_badge")
        settle(3.5)

        app.buttons["deck.skip"].tap()
        settle(1.0)
        Shot.save(app, "C06_after_skip_undo_enabled")

        tap(app.buttons["deck.filters"])
        settle(1.0)
        Shot.save(app, "C10_filters_sheet")
        app.swipeUp()
        settle(0.6)
        Shot.save(app, "C10b_filters_sheet_bottom")
    }

    func testC_OutOfCards() {
        let app = launch()
        let skip = app.buttons["deck.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 15))
        for _ in 0..<20 where skip.exists && skip.isHittable {
            skip.tap()
            settle(0.7)
        }
        settle(1.5)
        Shot.save(app, "C15_out_of_cards")
    }

    func testC_DarkAndDusk() {
        var app = launch(scheme: "dark")
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "J04_atklat_dark")
        app.terminate()

        app = launch(["-dusk", "on", "-quick", "today", "-front", "e01"])
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "K01_sovakar_dusk")
    }

    // MARK: E — event detail

    func testE_Detail() {
        let app = launch()
        tap(app.buttons["deck.details"], 15)
        settle(1.5)
        Shot.save(app, "E01_detail_top")
        app.swipeUp()
        settle(0.8)
        Shot.save(app, "E01b_detail_middle")
        app.swipeUp()
        app.swipeUp()
        settle(0.8)
        Shot.save(app, "E01c_detail_bottom")
    }

    // MARK: D — Izpētīt

    func testD_Explore() {
        let app = launch(["-tab", "explore"])
        let search = app.textFields["explore.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        settle(1.2)
        Shot.save(app, "D01_izpetit")
        app.swipeUp()
        settle(0.8)
        Shot.save(app, "D01b_izpetit_shelves")
        app.swipeDown()
        search.tap()
        settle(0.8)
        Shot.save(app, "D02_search_focus")
        search.typeText("dzess")
        settle(1.0)
        Shot.save(app, "D04_search_results_folding")
    }

    // MARK: F — Mani plāni (+ K04 wallet)

    func testF_Plans() {
        let app = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "calendar"])
        XCTAssertTrue(app.buttons["Saraksts"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "F01_plans_calendar")
        app.swipeUp()
        settle(0.6)
        Shot.save(app, "F01b_plans_day_agenda")
        app.swipeDown()

        app.terminate()

        let list = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "list"])
        XCTAssertTrue(list.buttons["Kalendārs"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(list, "F02_plans_list_conflict_cancelled")
    }

    func testK_Wallet() {
        let app = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "wallet"])
        settle(3)
        Shot.save(app, "K04_wallet_stacked")
        let open = app.buttons["Atvērt maku"]
        if open.waitForExistence(timeout: 6) {
            open.tap()
            settle(1.5)
            Shot.save(app, "K05_wallet_fanned")
        } else { XCTFail("wallet fan button missing") }
    }

    func testF_PlansDark() {
        let app = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "list"], scheme: "dark")
        XCTAssertTrue(app.buttons["Kalendārs"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "J05_plans_list_dark")
    }

    func testF_PlansEmpty() {
        let app = launch(["-tab", "plans", "-plansMode", "calendar"])
        settle(3)
        Shot.save(app, "F08_plans_empty")
    }

    // MARK: H — Profils + G — submission entry

    func testH_Profile() {
        let app = launch(["-seed", "plans", "-tab", "profile"])
        settle(3)
        Shot.save(app, "H01_profile")
        app.swipeUp()
        settle(0.8)
        Shot.save(app, "H01b_profile_settings")
        app.swipeUp()
        settle(0.8)
        Shot.save(app, "H01c_profile_bottom")
    }

    func testG_SubmitEntry() {
        let app = launch(["-tab", "explore"])
        XCTAssertTrue(app.textFields["explore.search"].waitForExistence(timeout: 15))
        for _ in 0..<4 { app.swipeUp() }
        let cta = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Pievieno'")).firstMatch
        if cta.waitForExistence(timeout: 4) {
            cta.tap()
            settle(1.2)
            Shot.save(app, "G01_submit_intro")
        } else {
            XCTFail("submit CTA not found")
        }
    }

    // MARK: J — languages

    func testJ_Languages() {
        for lang in ["en", "ru"] {
            let app = launch(lang: lang)
            XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
            settle(1.5)
            Shot.save(app, "J0\(lang == "en" ? 6 : 7)_atklat_\(lang)")
            app.terminate()

            let plans = launch(["-seed", "plans", "-tab", "plans", "-plansMode", "list"], lang: lang)
            settle(3)
            Shot.save(plans, "J0\(lang == "en" ? 6 : 7)b_plans_\(lang)")
            plans.terminate()
        }
    }
    // MARK: Round 2 additions

    func testE_SessionPicker() {
        let app = launch(["-seed", "plans", "-open", "e03"])
        let going = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Plānoju iet'")).firstMatch
        tap(going, 15)
        settle(1.2)
        Shot.save(app, "E06_session_picker")
    }

    func testE_CancelledAndPostponed() {
        var app = launch(["-seed", "plans", "-open", "e13"])
        settle(3)
        Shot.save(app, "E09_detail_cancelled")
        app.terminate()
        app = launch(["-open", "e14"])
        settle(3)
        Shot.save(app, "E10_detail_postponed")
    }

    func testE_GoingStamp() {
        let app = launch(["-seed", "plans", "-open", "e08"])
        let going = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Plānoju iet'")).firstMatch
        XCTAssertTrue(going.waitForExistence(timeout: 15))
        settle(1.0)
        going.tap()
        Thread.sleep(forTimeInterval: 0.12)
        Shot.save(app, "E_EJU_stamp_mid_animation")
        settle(1.5)
        Shot.save(app, "E_EJU_after")
    }

    func testG_Validation() {
        var app = launch(["-route", "submit"])
        tap(app.buttons["Sākt"], 15)
        settle(0.8)
        tap(app.buttons["Turpināt"])
        settle(1.0)
        Shot.save(app, "G13_submit_validation_errors")
        app.terminate()

        app = launch(["-route", "submit", "-submitStep", "5"])
        tap(app.buttons["Turpināt"], 15)
        settle(1.0)
        Shot.save(app, "G06_submit_image_required")
    }

    func testK_LottieDark() {
        var app = launch(["-tab", "plans", "-plansMode", "calendar"], scheme: "dark")
        settle(3)
        Shot.save(app, "F08_plans_empty_dark_lottie")
        app.terminate()

        app = launch(scheme: "dark")
        let skip = app.buttons["deck.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 15))
        for _ in 0..<20 where skip.exists && skip.isHittable {
            skip.tap()
            settle(0.7)
        }
        settle(1.5)
        Shot.save(app, "C15_out_of_cards_dark_lottie")
    }

    func testJ_DynamicTypeXL() {
        let xl = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXL"]
        var app = launch(xl)
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
        settle(1.5)
        Shot.save(app, "J03_atklat_dynamic_type_XL")
        app.terminate()
        app = launch(xl + ["-open", "e01"])
        settle(3)
        Shot.save(app, "J03b_detail_dynamic_type_XL")
    }

    func testK_ReduceMotion() {
        let app = launch(["-reduceMotion", "YES"])
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 15))
        settle(1.5)
        app.buttons["deck.interested"].tap()
        Thread.sleep(forTimeInterval: 0.35)
        Shot.save(app, "C05_reduce_motion_no_stub_flight")
        settle(1.2)
        Shot.save(app, "C05b_reduce_motion_after")
    }
}
