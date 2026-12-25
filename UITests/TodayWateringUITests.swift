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

        app.buttons["savia_tab_hoy"].tap()
        let wateringHeader = app.staticTexts["Regar hoy · 1"]
        XCTAssertTrue(wateringHeader.waitForExistence(timeout: 5))
        // Verifica que el contenido de Hoy encaja en el ancho de pantalla sin desbordar.
        let screenWidth = app.frame.width
        XCTAssertGreaterThanOrEqual(wateringHeader.frame.minX, 0)
        XCTAssertLessThanOrEqual(wateringHeader.frame.maxX, screenWidth + 1)
        let calendarTabButton = app.buttons["Vista Calendario"]
        XCTAssertGreaterThanOrEqual(calendarTabButton.frame.minX, 0)
        XCTAssertLessThanOrEqual(calendarTabButton.frame.maxX, screenWidth + 1)
        let heroWeather = app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Invierno' OR label CONTAINS 'Primavera' OR label CONTAINS 'Verano' OR label CONTAINS 'Otoño'")).firstMatch
        XCTAssertTrue(heroWeather.exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'iluminada'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Monsti"].exists)
        XCTAssertTrue(app.staticTexts["Salón"].exists)

        // @REQ-102 Vista Calendario mensual de riego y navegación a la ficha de la planta
        let todayTabMinY = app.buttons["Vista Hoy"].frame.minY
        app.buttons["Vista Calendario"].tap()
        XCTAssertTrue(app.buttons["Mes siguiente"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["Vista Hoy"].frame.minY, todayTabMinY, accuracy: 1.5)
        let calendarPlant = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Ver ficha de Monsti'")).firstMatch
        XCTAssertTrue(calendarPlant.waitForExistence(timeout: 5))
        calendarPlant.tap()
        XCTAssertTrue(app.navigationBars["Monsti"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Próximo riego'")).firstMatch.exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Mes siguiente"].tap()
        app.buttons["Mes anterior"].tap()
        app.buttons["Vista Hoy"].tap()

        // @REQ-102 Comprobar sustrato húmedo pospone el riego sin marcar como regada
        let checkSoil = app.buttons["Comprobar sustrato de Monsti"]
        XCTAssertTrue(checkSoil.waitForExistence(timeout: 5))
        checkSoil.tap()
        let slightlyMoist = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Algo húmeda'")).firstMatch
        XCTAssertTrue(slightlyMoist.waitForExistence(timeout: 5))
        slightlyMoist.tap()

        XCTAssertTrue(app.staticTexts["Hoy no toca regar ninguna planta"].waitForExistence(timeout: 5))

        // Verificar que se puede añadir otra planta y usar "Revisar todas" y "Marcar todos"
        addManualPlant(suggestion: "Monstera deliciosa (Costilla de Adán)", nickname: "Moni 2", roomName: "Salón")
        addManualPlant(suggestion: "Monstera deliciosa (Costilla de Adán)", nickname: "Moni 3", roomName: "Salón")
        app.buttons["savia_tab_hoy"].tap()
        let reviewAll = app.buttons["Revisar sustrato de todas las plantas de hoy"]
        XCTAssertTrue(reviewAll.waitForExistence(timeout: 5))
        let markAll = app.buttons["Marcar todos los riegos de hoy como hechos"]
        XCTAssertTrue(markAll.waitForExistence(timeout: 5))
        markAll.tap()
        XCTAssertTrue(app.staticTexts["Hoy no toca regar ninguna planta"].waitForExistence(timeout: 5))

        // Verifica en la ficha de Moni 2 que quedó registrada como "Regada hoy" y permite dar feedback adaptativo.
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        let moni2Row = app.buttons["Moni 2, Monstera deliciosa, en Salón"]
        XCTAssertTrue(moni2Row.waitForExistence(timeout: 5))
        moni2Row.tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Regada hoy'")).firstMatch.waitForExistence(timeout: 5))
        let lessWaterFeedback = app.buttons["Feedback de riego: Menos riego"]
        XCTAssertTrue(lessWaterFeedback.waitForExistence(timeout: 5))
        lessWaterFeedback.tap()
        XCTAssertTrue(app.staticTexts["Histórico reciente"].waitForExistence(timeout: 5))

        // @REQ-102 Abrir el histórico de riego, borrar un riego erróneo y comprobar que vuelve a "Próximo riego: hoy"
        let openHistory = app.buttons["Ver y editar histórico de riego"]
        XCTAssertTrue(openHistory.waitForExistence(timeout: 5))
        openHistory.tap()
        let deleteWatered = app.buttons["Borrar registro Regada"]
        XCTAssertTrue(deleteWatered.waitForExistence(timeout: 5))
        deleteWatered.tap()
        app.buttons["Cerrar"].tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Próximo riego: hoy'")).firstMatch.waitForExistence(timeout: 5))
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

        app.buttons["savia_tab_hoy"].tap()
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

        app.buttons["savia_tab_ajustes"].tap()
        let reminderSwitch = app.switches.containing(NSPredicate(format: "label CONTAINS 'Aviso diario de riego'")).firstMatch
        XCTAssertTrue(reminderSwitch.waitForExistence(timeout: 5))
        reminderSwitch.tap()

        let timePicker = app.datePickers["Hora del aviso"]
        XCTAssertTrue(timePicker.waitForExistence(timeout: 5))

        let nineAM = app.buttons["09:00"]
        XCTAssertTrue(nineAM.waitForExistence(timeout: 5))
        nineAM.tap()

        reminderSwitch.tap()
        XCTAssertFalse(nineAM.waitForExistence(timeout: 2))
    }

    @MainActor
    private func createHouseAndRoom(roomName: String, outdoor: Bool) {
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_casa"].tap()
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
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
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
