import XCTest

/// 375 pt width (iPhone SE). CI runs this class alone on an SE simulator it creates.
final class SmallScreenUITests: XCTestCase {

    override func setUp() { continueAfterFailure = true }

    func testSmall_DeckAndWallet() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light"]
        app.launch()
        XCTAssertTrue(app.buttons["deck.interested"].waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 1.5)
        Shot.save(app, "J01_375_atklat")
        app.terminate()

        let w = XCUIApplication()
        w.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light", "-seed", "plans", "-tab", "plans", "-plansMode", "wallet"]
        w.launch()
        Thread.sleep(forTimeInterval: 3)
        let open = w.buttons["Atvērt maku"]
        if open.waitForExistence(timeout: 6) { open.tap(); Thread.sleep(forTimeInterval: 1.5) }
        Shot.save(w, "J01b_375_wallet_fanned")
    }

    func testSmall_EmptyAndOnboarding() {
        for (name, args) in [("J01c_375_offline", ["-net", "off"]), ("J01d_375_onboarding", ["-onboarded", "NO"]),
                             ("J01e_375_detail", ["-open", "e15"]), ("J01f_375_explore", ["-tab", "explore"]),
                             ("J01g_375_offline_AX3", ["-net", "off", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])] {
            let app = XCUIApplication()
            app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light"] + args
            app.launch()
            Thread.sleep(forTimeInterval: 3)
            Shot.save(app, name)
            if name == "J01c_375_offline" { XCTAssertTrue(app.buttons["Skatīt Mani plāni"].isHittable) }
            app.terminate()
        }
    }
}
