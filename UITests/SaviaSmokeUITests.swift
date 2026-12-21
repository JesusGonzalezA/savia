import XCTest

final class SaviaSmokeUITests: XCTestCase {
    @MainActor
    func testAppLaunchesWithMainTabs() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["savia_tab_hoy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["savia_tab_jardin"].exists)
        XCTAssertTrue(app.buttons["savia_tab_escaner"].exists)
        XCTAssertTrue(app.buttons["savia_tab_ajustes"].exists)
    }

    @MainActor
    func testSwipeBetweenTabsAndWheelDock() {
        let app = XCUIApplication()
        app.launchArguments.append("UITEST_MODE")
        app.launch()

        let hoyTab = app.buttons["savia_tab_hoy"]
        let jardinTab = app.buttons["savia_tab_jardin"]
        let escanerTab = app.buttons["savia_tab_escaner"]
        let ajustesTab = app.buttons["savia_tab_ajustes"]

        XCTAssertTrue(hoyTab.waitForExistence(timeout: 5))
        XCTAssertTrue(hoyTab.isSelected)

        app.swipeLeft()
        XCTAssertTrue(jardinTab.isSelected)

        app.swipeLeft()
        XCTAssertTrue(escanerTab.isSelected)

        app.swipeRight()
        XCTAssertTrue(jardinTab.isSelected)

        ajustesTab.tap()
        XCTAssertTrue(ajustesTab.isSelected)
    }
}
