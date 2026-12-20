import XCTest

final class SaviaSmokeUITests: XCTestCase {
    @MainActor
    func testAppLaunchesWithMainTabs() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Hoy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Plantas"].exists)
        XCTAssertTrue(app.tabBars.buttons["Casa"].exists)
        XCTAssertTrue(app.tabBars.buttons["Ajustes"].exists)
    }
}
