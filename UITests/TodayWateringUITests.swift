import XCTest

final class TodayWateringUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
    }

    @MainActor
    func testWateringTodayAndMarkDone() {
        app.launchArguments = ["UITEST_MODE"]
        app.launch()

        createHouseAndRoom(roomName: "Salón", outdoor: false)
        addManualPlant(suggestion: "Monstera deliciosa (Costilla de Adán)", nickname: "Monsti", roomName: "Salón")

        app.tabBars.buttons["Hoy"].tap()
        XCTAssertTrue(app.staticTexts["Regar hoy · 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Monsti"].exists)
        XCTAssertTrue(app.staticTexts["Salón"].exists)

        // @REQ-102 Vista Calendario mensual de riego
        app.buttons["Vista Calendario"].tap()
        XCTAssertTrue(app.buttons["Mes siguiente"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Monsti"].exists)
        app.buttons["Mes siguiente"].tap()
        app.buttons["Mes anterior"].tap()
        app.buttons["Vista Hoy"].tap()

        let markDone = app.buttons["Marcar Monsti como regada"]
        XCTAssertTrue(markDone.waitForExistence(timeout: 5))
        markDone.tap()

        XCTAssertTrue(app.staticTexts["Hoy no toca regar ninguna planta"].waitForExistence(timeout: 5))

        // Verifica en la ficha de la planta que quedó registrada como "Regada hoy".
        app.tabBars.buttons["Plantas"].tap()
        let monstiRow = app.buttons["Monsti, Monstera deliciosa, en Salón"]
        XCTAssertTrue(monstiRow.waitForExistence(timeout: 5))
        monstiRow.tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Regada hoy'")).firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testRainPostponesOutdoorPlantOnly() {
        app.launchArguments = ["UITEST_MODE", "UITEST_RAIN_MODE"]
        app.launch()

        createHouseAndRoom(roomName: "Salón", outdoor: false)
        addRoom(roomName: "Terraza", outdoor: true)

        addManualPlant(suggestion: "Monstera deliciosa (Costilla de Adán)", nickname: "Monsti", roomName: "Salón", exposureAccessibilityLabel: nil)
        addManualPlant(suggestion: "Salvia rosmarinus (Romero)", nickname: "", roomName: "Terraza", exposureAccessibilityLabel: "Posición: Al descubierto")
        addManualPlant(suggestion: "Salvia rosmarinus (Romero)", nickname: "Romero techo", roomName: "Terraza", exposureAccessibilityLabel: "Posición: Bajo techo o pérgola")

        app.tabBars.buttons["Hoy"].tap()
        XCTAssertTrue(app.staticTexts["Regar hoy · 2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Puedes saltártelo"].exists)
        XCTAssertTrue(app.buttons["Marcar Monsti como regada"].exists)
        XCTAssertTrue(app.buttons["Marcar Romero techo como regada"].exists)
        XCTAssertTrue(app.buttons["Regar Romero igualmente"].exists)
        XCTAssertTrue(app.staticTexts["Terraza · Previsión de lluvia"].exists)

        app.buttons["Regar Romero igualmente"].tap()
        XCTAssertFalse(app.buttons["Regar Romero igualmente"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Marcar Monsti como regada"].exists)
        XCTAssertTrue(app.buttons["Marcar Romero techo como regada"].exists)
    }

    @MainActor
    func testToggleDailyReminderInSettings() {
        app.launchArguments = ["UITEST_MODE"]
        app.launch()

        app.tabBars.buttons["Ajustes"].tap()
        let reminderSwitch = app.switches.containing(NSPredicate(format: "label CONTAINS 'Aviso diario de riego'")).firstMatch
        XCTAssertTrue(reminderSwitch.waitForExistence(timeout: 5))
        reminderSwitch.tap()

        let nineAM = app.buttons["09:00"]
        XCTAssertTrue(nineAM.waitForExistence(timeout: 5))
        nineAM.tap()

        reminderSwitch.tap()
        XCTAssertFalse(nineAM.waitForExistence(timeout: 2))
    }

    @MainActor
    private func createHouseAndRoom(roomName: String, outdoor: Bool) {
        app.tabBars.buttons["Casa"].tap()
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
        app.buttons["Crear mi casa"].tap()

        let houseName = app.textFields["Nombre de la casa"]
        XCTAssertTrue(houseName.waitForExistence(timeout: 5))
        houseName.tap()
        houseName.typeText("Mi piso\n")
        app.buttons["Usar ubicación actual"].tap()
        app.buttons["Guardar casa"].tap()

        XCTAssertTrue(app.staticTexts["Mi piso"].waitForExistence(timeout: 5))
        addRoom(roomName: roomName, outdoor: outdoor)
    }

    @MainActor
    private func addRoom(roomName: String, outdoor: Bool) {
        XCTAssertTrue(app.buttons["Añadir estancia"].waitForExistence(timeout: 5))
        app.buttons["Añadir estancia"].tap()

        let field = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("\(roomName)\n")
        if outdoor {
            app.buttons["Exterior"].tap()
        }
        app.buttons["Guardar estancia"].tap()

        let placementLabel = outdoor ? "exterior" : "interior"
        let obstructionLabel = outdoor ? "despejada" : "calle o edificios enfrente"
        XCTAssertTrue(app.buttons["\(roomName), \(placementLabel), \(obstructionLabel), 0 plantas"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func addManualPlant(suggestion: String, nickname: String, roomName: String, exposureAccessibilityLabel: String? = nil) {
        app.tabBars.buttons["Plantas"].tap()
        XCTAssertTrue(app.buttons["Añadir planta"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Añadir planta"].firstMatch.tap()

        XCTAssertTrue(app.buttons["Escribir especie a mano"].waitForExistence(timeout: 5))
        app.buttons["Escribir especie a mano"].tap()
        if suggestion.contains("Romero") {
            let speciesField = app.textFields["Nombre de la especie"]
            speciesField.tap()
            speciesField.typeText("Romero\n")
        }
        let chip = app.buttons[suggestion]
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        chip.tap()

        if !nickname.isEmpty {
            let nickField = app.textFields["Apodo de la planta"]
            nickField.tap()
            nickField.typeText("\(nickname)\n")
        }

        app.buttons["Estancia: \(roomName)"].tap()
        if let exposureAccessibilityLabel {
            let exposureButton = app.buttons[exposureAccessibilityLabel]
            XCTAssertTrue(exposureButton.waitForExistence(timeout: 3))
            exposureButton.tap()
        }
        app.buttons["Guardar planta"].tap()
        XCTAssertFalse(app.navigationBars["Añadir planta"].waitForExistence(timeout: 2))
    }
}
