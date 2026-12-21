import XCTest

final class PlantsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments.append("UITEST_MODE")
        app.launch()
    }

    @MainActor
    func testFullM3PlantsFlow() {
        setupHouseAndTwoRooms()

        // @REQ-040 @REQ-041 Identificar planta con foto de muestra y verificar VoiceOver confianza
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        XCTAssertTrue(app.buttons["Añadir planta"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Añadir planta"].firstMatch.tap()

        XCTAssertTrue(app.buttons["Identificar con foto de muestra"].waitForExistence(timeout: 5))
        app.buttons["Identificar con foto de muestra"].tap()

        let candidate = app.buttons["Monstera deliciosa, Costilla de Adán, 92 por ciento de confianza"]
        XCTAssertTrue(candidate.waitForExistence(timeout: 5))
        candidate.tap()

        let nicknameField = app.textFields["Apodo de la planta"]
        nicknameField.tap()
        nicknameField.typeText("Monsti")

        app.buttons["Estancia: Salón"].tap()
        app.buttons["Guardar planta"].tap()

        let monstiRow = app.buttons["Monsti, Monstera deliciosa, en Salón"]
        XCTAssertTrue(monstiRow.waitForExistence(timeout: 5))

        // @REQ-045 Abrir ficha de cuidados desde la base de datos local + hábitat + toxicidad
        monstiRow.tap()
        XCTAssertTrue(app.staticTexts["Cuidados"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Interior'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Luz indirecta brillante"].exists)
        XCTAssertTrue(app.staticTexts["Ficha botánica local de Savia."].exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Tóxica para mascotas'")).firstMatch.exists)

        // @REQ-046 Editar apodo de Monsti a Costilla
        app.buttons["Editar planta"].tap()
        let editNickname = app.textFields["Editar apodo"]
        XCTAssertTrue(editNickname.waitForExistence(timeout: 5))
        editNickname.tap()
        if let existing = editNickname.value as? String {
            editNickname.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: existing.count))
        }
        editNickname.typeText("Costilla")
        app.buttons["Guardar cambios"].tap()

        XCTAssertTrue(app.navigationBars["Costilla"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        // @REQ-042 Añadir planta escribiendo la especie a mano
        app.buttons["Añadir planta"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Escribir especie a mano"].waitForExistence(timeout: 5))
        app.buttons["Escribir especie a mano"].tap()
        let speciesField = app.textFields["Nombre de la especie"]
        speciesField.tap()
        speciesField.typeText("Romero\n")
        let romeroSuggestion = app.buttons["Salvia rosmarinus (Romero)"]
        XCTAssertTrue(romeroSuggestion.waitForExistence(timeout: 5))
        romeroSuggestion.tap()
        app.buttons["Estancia: Terraza"].tap()
        app.buttons["Guardar planta"].tap()

        let romeroRow = app.buttons["Romero, Salvia rosmarinus, en Terraza"]
        XCTAssertTrue(romeroRow.waitForExistence(timeout: 5))

        // @REQ-050 Buscar por nombre científico y búsqueda sin resultados
        let searchField = app.textFields["Buscar planta"]
        searchField.tap()
        searchField.typeText("rosmarin")
        XCTAssertTrue(romeroRow.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Costilla, Monstera deliciosa, en Salón"].exists)

        app.buttons["Limpiar búsqueda"].tap()
        searchField.tap()
        searchField.typeText("Cactus")
        XCTAssertTrue(app.staticTexts["No tienes ninguna planta que coincida con Cactus"].waitForExistence(timeout: 3))
        app.buttons["Limpiar búsqueda"].tap()

        // @REQ-047 Mover Romero de Terraza a Salón (confirma aviso de poca luz)
        romeroRow.tap()
        XCTAssertTrue(app.buttons["Mover de estancia"].waitForExistence(timeout: 5))
        app.buttons["Mover de estancia"].tap()
        app.sheets.buttons["Salón"].tap()
        let moveWarningAlert = app.alerts["¿Mover a Salón igualmente?"]
        XCTAssertTrue(moveWarningAlert.waitForExistence(timeout: 5))
        moveWarningAlert.buttons["Mover igualmente"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let movedRomero = app.buttons["Romero, Salvia rosmarinus, en Salón"]
        XCTAssertTrue(movedRomero.waitForExistence(timeout: 5))

        // @REQ-048 Borrar planta confirmando alerta
        movedRomero.tap()
        app.buttons["Borrar planta"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Borrar planta"].tap()

        XCTAssertFalse(movedRomero.waitForExistence(timeout: 2))
    }

    @MainActor
    func testScannerPokedexRoomFitAndWishlist() {
        setupHouseAndTwoRooms()

        // @REQ-053 Abrir Escáner: antes de escanear, la lámina #001 aparece ensombrecida ("por descubrir")
        app.buttons["savia_tab_escaner"].tap()
        let shadedPlate = app.buttons.containing(NSPredicate(format: "label CONTAINS '#001' AND label CONTAINS 'por descubrir'")).firstMatch
        XCTAssertTrue(shadedPlate.waitForExistence(timeout: 5))

        // Escanear foto de muestra desbloquea la especie y muestra su carta coleccionable
        let scanButton = app.buttons["Escanear foto de muestra"]
        XCTAssertTrue(scanButton.waitForExistence(timeout: 5))
        scanButton.tap()

        let candidate = app.buttons["Monstera deliciosa, Costilla de Adán, Interior, 92 por ciento de confianza"]
        XCTAssertTrue(candidate.waitForExistence(timeout: 5))
        candidate.tap()

        // Verificar hábitat Interior, cuidados y compatibilidad con Salón/Terraza
        XCTAssertTrue(app.staticTexts["¿Dónde ponerla en tu casa?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Interior'")).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Luz indirecta brillante"].exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Terraza: No recomendada'")).firstMatch.exists)

        // Guardar en deseos, volver al catálogo (ya figura descubierta) y abrir Deseos
        app.buttons["Guardar en deseos"].tap()
        XCTAssertTrue(app.buttons["Quitar de deseos"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let unlockedPlate = app.buttons.containing(NSPredicate(format: "label CONTAINS '#001' AND label CONTAINS 'descubierta'")).firstMatch
        XCTAssertTrue(unlockedPlate.waitForExistence(timeout: 5))

        app.buttons["scanner_mode_wishlist"].tap()
        XCTAssertTrue(app.staticTexts["Costilla de Adán"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Salón'")).firstMatch.exists)

        // Añadir a mis plantas desde deseos precargando la especie
        app.buttons["Añadir a mis plantas"].tap()
        XCTAssertTrue(app.navigationBars["Añadir planta"].waitForExistence(timeout: 5))
        app.buttons["Guardar planta"].tap()
        XCTAssertFalse(app.navigationBars["Añadir planta"].waitForExistence(timeout: 2))

        // Comprobar que aparece en Jardín -> Plantas
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        XCTAssertTrue(app.buttons["Costilla de Adán, Monstera deliciosa, en Salón"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func setupHouseAndTwoRooms() {
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_casa"].tap()
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
        app.buttons["Crear mi casa"].tap()

        let houseName = app.textFields["Nombre de la casa"]
        XCTAssertTrue(houseName.waitForExistence(timeout: 5))
        houseName.tap()
        houseName.typeText("Mi piso")
        app.buttons["Usar ubicación actual"].tap()
        app.buttons["Guardar casa"].tap()

        XCTAssertTrue(app.buttons["Añadir estancia"].waitForExistence(timeout: 5))
        app.buttons["Añadir estancia"].tap()
        let salonName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(salonName.waitForExistence(timeout: 5))
        salonName.tap()
        salonName.typeText("Salón\n")
        app.buttons["Despeje del cielo: Patio interior o toldo. Patio interior, toldo fijo o muy poca vista del cielo"].tap()
        app.buttons["Guardar estancia"].tap()
        XCTAssertTrue(app.buttons["Salón, interior, patio interior o toldo, 0 plantas"].waitForExistence(timeout: 5))

        app.buttons["Añadir estancia"].tap()
        let terrazaName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(terrazaName.waitForExistence(timeout: 5))
        terrazaName.tap()
        terrazaName.typeText("Terraza\n")
        app.buttons["Exterior"].tap()
        app.buttons["Guardar estancia"].tap()
        XCTAssertTrue(app.buttons["Terraza, exterior, despejada, 0 plantas"].waitForExistence(timeout: 5))
    }
}
