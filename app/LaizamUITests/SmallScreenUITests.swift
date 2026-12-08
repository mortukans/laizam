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
}
