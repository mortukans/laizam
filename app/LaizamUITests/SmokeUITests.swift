import XCTest

/// Launches the app in a few configurations and saves real simulator screenshots for design review.
/// CI points TEST_RUNNER_SCREENSHOT_DIR at the `screenshots` artifact.
final class SmokeUITests: XCTestCase {

    override func setUp() { continueAfterFailure = true }

    func testLaunchShowsDiscover() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "lv", "-scheme", "light"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Atklāt"].waitForExistence(timeout: 15))
        sleep(2)
        Shot.save(app, "C01_atklat_deck")
    }
}

enum Shot {
    static func save(_ app: XCUIApplication, _ name: String) {
        let png = app.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        XCTContext.runActivity(named: "shot \(name)") { $0.add(attachment) }
        guard let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"], !dir.isEmpty else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }
}
