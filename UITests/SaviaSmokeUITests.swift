import XCTest

final class SaviaSmokeUITests: XCTestCase {
    @MainActor
    func testAppLaunchesWithMainTabs() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["savia_tab_hoy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["savia_tab_plantas"].exists)
        XCTAssertTrue(app.buttons["savia_tab_casa"].exists)
        XCTAssertTrue(app.buttons["savia_tab_ajustes"].exists)
    }

    @MainActor
    func testSwipeBetweenTabsAndWheelDock() {
        let app = XCUIApplication()
        app.launchArguments.append("UITEST_MODE")
        app.launch()

        let hoyTab = app.buttons["savia_tab_hoy"]
        let plantasTab = app.buttons["savia_tab_plantas"]
        let casaTab = app.buttons["savia_tab_casa"]
        let ajustesTab = app.buttons["savia_tab_ajustes"]

        XCTAssertTrue(hoyTab.waitForExistence(timeout: 5))
        XCTAssertTrue(hoyTab.isSelected)

        app.swipeLeft()
        XCTAssertTrue(plantasTab.isSelected)

        app.swipeLeft()
        XCTAssertTrue(casaTab.isSelected)

        app.swipeRight()
        XCTAssertTrue(plantasTab.isSelected)

        ajustesTab.tap()
        XCTAssertTrue(ajustesTab.isSelected)
    }
}
