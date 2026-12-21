import XCTest

final class HouseAndRoomsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments.append("UITEST_MODE")
        app.launch()
    }

    @MainActor
    func testDirectHouseOnboardingFromTodayTab() {
        // @REQ-001 Primera apertura permite crear la casa directamente desde Hoy
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
        app.buttons["Crear mi casa"].tap()

        let nameField = app.textFields["Nombre de la casa"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Casa Jardín")
        app.buttons["Usar ubicación actual"].tap()
        app.buttons["Guardar casa"].tap()

        XCTAssertTrue(app.staticTexts["Aún no tienes plantas"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCreateEditAndDeleteHouseByManualAddress() {
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_casa"].tap()
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
        app.buttons["Crear mi casa"].tap()

        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'nunca tu dirección exacta'")).firstMatch.waitForExistence(timeout: 5))

        let nameField = app.textFields["Nombre de la casa"]
        XCTAssertTrue(nameField.exists)
        nameField.tap()
        nameField.typeText("Mi piso")

        let addressField = app.textFields["Buscar dirección o ciudad"]
        addressField.tap()
        addressField.typeText("Calle de Alcalá 50, Madrid")
        app.buttons["Buscar"].tap()

        let resultButton = app.buttons["Elegir Madrid, España"]
        XCTAssertTrue(resultButton.waitForExistence(timeout: 5))
        resultButton.tap()

        app.buttons["Guardar casa"].tap()

        XCTAssertTrue(app.staticTexts["Mi piso"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Madrid (zona aproximada)"].exists)
        XCTAssertTrue(app.staticTexts["Añade tu primera estancia, por ejemplo el salón o la terraza"].exists)

        // @REQ-004 Editar casa
        app.buttons["Editar"].tap()
        let editNameField = app.textFields["Nombre de la casa"]
        XCTAssertTrue(editNameField.waitForExistence(timeout: 5))
        editNameField.tap()
        if let existing = editNameField.value as? String {
            editNameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        editNameField.typeText("Casa de Madrid")
        app.buttons["Guardar cambios"].tap()

        XCTAssertTrue(app.staticTexts["Casa de Madrid"].waitForExistence(timeout: 5))

        // @REQ-005 Borrar casa
        app.buttons["Borrar casa"].tap()
        let confirmAlert = app.alerts.firstMatch
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: 5))
        confirmAlert.buttons["Borrar casa"].tap()

        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCreateEditAndDeleteRooms() {
        createHouseUsingCurrentLocation(name: "Mi piso")

        // @REQ-020 Crear estancia interior midiendo orientación con la brújula
        app.buttons["Añadir estancia"].tap()
        let nameField = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText("Salón\n")

        let compassButton = app.buttons["Medir con la brújula"]
        XCTAssertTrue(compassButton.waitForExistence(timeout: 5))
        compassButton.tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Sur (180°)'")).firstMatch.waitForExistence(timeout: 5))

        app.buttons["Despeje del cielo: Despejada. Sin edificios ni obstáculos altos delante"].tap()
        app.switches["Calefacción"].tap()
        XCTAssertTrue(app.buttons["Subir temperatura de calefacción"].waitForExistence(timeout: 3))
        app.buttons["Subir temperatura de calefacción"].tap()
        let heatPumpSwitch = app.switches.containing(NSPredicate(format: "label CONTAINS 'Bomba de frío/calor'")).firstMatch
        XCTAssertTrue(heatPumpSwitch.exists)
        heatPumpSwitch.tap()
        app.buttons["Guardar estancia"].tap()

        XCTAssertTrue(app.buttons["Salón, interior, despejada, 0 plantas"].waitForExistence(timeout: 5))

        // @REQ-020 Crear estancia exterior sin preguntas de climatización ni humedad manual, con toldo retráctil
        app.buttons["Añadir estancia"].tap()
        let outdoorName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(outdoorName.waitForExistence(timeout: 5))
        outdoorName.tap()
        outdoorName.typeText("Terraza\n")
        app.buttons["Exterior"].tap()
        XCTAssertFalse(app.switches["Calefacción"].exists)
        XCTAssertFalse(app.staticTexts["Humedad percibida (opcional)"].exists)
        app.switches["Tiene toldo retráctil"].tap()
        app.buttons["Guardar estancia"].tap()

        XCTAssertTrue(app.buttons["Terraza, exterior, despejada, 0 plantas"].waitForExistence(timeout: 5))

        // @REQ-024 Añadir planta directamente desde una estancia con la estancia preseleccionada
        let addFromRoomButton = app.buttons["Añadir planta en Salón"]
        XCTAssertTrue(addFromRoomButton.waitForExistence(timeout: 5))
        addFromRoomButton.tap()
        XCTAssertTrue(app.buttons["Escribir especie a mano"].waitForExistence(timeout: 5))
        app.buttons["Escribir especie a mano"].tap()
        let speciesChip = app.buttons["Monstera deliciosa (Costilla de Adán)"]
        XCTAssertTrue(speciesChip.waitForExistence(timeout: 5))
        speciesChip.tap()
        app.buttons["Guardar planta"].tap()
        XCTAssertTrue(app.buttons["Salón, interior, despejada, 1 planta"].waitForExistence(timeout: 5))

        // @REQ-022 Editar estancia (renombrar + despeje)
        app.buttons["Salón, interior, despejada, 1 planta"].tap()
        let editRoomName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(editRoomName.waitForExistence(timeout: 5))
        editRoomName.tap()
        if let existing = editRoomName.value as? String {
            editRoomName.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        editRoomName.typeText("Salón comedor\n")
        let courtyardOption = app.buttons["Despeje del cielo: Patio interior o toldo. Patio interior, toldo fijo o muy poca vista del cielo"]
        XCTAssertTrue(courtyardOption.waitForExistence(timeout: 5))
        courtyardOption.tap()
        app.buttons["Guardar cambios"].tap()

        XCTAssertTrue(app.buttons["Salón comedor, interior, patio interior o toldo, 1 planta"].waitForExistence(timeout: 5))

        // @REQ-023 Borrar estancia vacía
        app.buttons["Terraza, exterior, despejada, 0 plantas"].tap()
        app.buttons["Borrar estancia"].tap()
        app.sheets.buttons["Borrar estancia"].tap()

        XCTAssertFalse(app.buttons["Terraza, exterior, despejada, 0 plantas"].waitForExistence(timeout: 2))
    }

    @MainActor
    func testSaveAndDeleteAISecretInSettings() {
        app.buttons["savia_tab_ajustes"].tap()
        XCTAssertTrue(app.staticTexts["Claves de IA"].waitForExistence(timeout: 5))

        // Configurar primera clave (Pl@ntNet): primero rechaza una clave inválida
        app.buttons["Configurar"].firstMatch.tap()
        let secureField = app.secureTextFields["Campo para Clave de Pl@ntNet"]
        XCTAssertTrue(secureField.waitForExistence(timeout: 5))
        secureField.tap()
        secureField.typeText("invalid-key-0000")
        app.buttons["Validar y guardar clave"].tap()

        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'La clave de Pl@ntNet no es válida'")).firstMatch.waitForExistence(timeout: 5))

        // Ahora reemplaza por una clave válida
        secureField.tap()
        if let existing = secureField.value as? String {
            secureField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        secureField.typeText("fake-plantnet-key-7f2a")
        app.buttons["Validar y guardar clave"].tap()

        let activeSecret = app.descendants(matching: .any)["Pl@ntNet, activa, terminada en 7 f 2 a"]
        XCTAssertTrue(activeSecret.waitForExistence(timeout: 5))

        // Probar clave guardada
        app.buttons["Probar"].tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'la clave responde correctamente'")).firstMatch.waitForExistence(timeout: 5))

        // Borrar clave
        app.buttons["Borrar"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Borrar"].tap()

        XCTAssertFalse(activeSecret.waitForExistence(timeout: 2))
        XCTAssertTrue(app.descendants(matching: .any)["Pl@ntNet, sin configurar"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func createHouseUsingCurrentLocation(name: String) {
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_casa"].tap()
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
        app.buttons["Crear mi casa"].tap()

        let nameField = app.textFields["Nombre de la casa"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText(name)
        app.buttons["Usar ubicación actual"].tap()
        app.buttons["Guardar casa"].tap()

        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
    }
}
