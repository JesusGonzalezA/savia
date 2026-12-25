import XCTest

final class EnvironmentAdviceUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UITEST_MODE", "UITEST_FROST_MODE"]
        app.launch()
    }

    @MainActor
    func testFrostVentilationRelocationAndDeleteAllData() {
        // 1. Casa + Pasillo (interior, poca luz, calefacción + ventana) + Terraza (exterior, sol directo)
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

        // Pasillo con patio interior o toldo, calefacción y ventana
        app.buttons["Añadir estancia"].tap()
        let pasilloName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(pasilloName.waitForExistence(timeout: 5))
        pasilloName.tap()
        pasilloName.typeText("Pasillo\n")
        app.buttons["Despeje del cielo: Patio interior o toldo. Patio interior, toldo fijo o muy poca vista del cielo"].tap()
        app.switches["Calefacción"].tap()
        app.switches["Ventana que se puede abrir"].tap()
        app.buttons["Guardar estancia"].tap()
        XCTAssertTrue(app.buttons["Pasillo, interior, patio interior o toldo, 0 plantas"].waitForExistence(timeout: 5))

        // Terraza exterior despejada orientada al sur (brújula)
        app.buttons["Añadir estancia"].tap()
        let terrazaName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(terrazaName.waitForExistence(timeout: 5))
        terrazaName.tap()
        terrazaName.typeText("Terraza\n")
        app.buttons["Exterior"].tap()
        app.buttons["Medir con la brújula"].tap()
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Sur (180°)'")).firstMatch.waitForExistence(timeout: 5))
        app.buttons["Guardar estancia"].tap()
        XCTAssertTrue(app.buttons["Terraza, exterior, despejada, 0 plantas"].waitForExistence(timeout: 5))

        // 2. Añadir Romero en Pasillo (mal ubicado y junto a calefacción activa) y Albahaca en Terraza (sensible a heladas)
        addManualPlant(speciesChip: "Salvia rosmarinus (Romero)", customSpecies: nil, roomName: "Pasillo", climateAccessibilityLabel: "Climatización: Junto a calefacción")
        addManualPlant(speciesChip: nil, customSpecies: "Ocimum basilicum", roomName: "Terraza", climateAccessibilityLabel: nil)

        // 3. Verificar consejos en pantalla Hoy (@REQ-140, @REQ-141)
        app.buttons["savia_tab_hoy"].tap()
        XCTAssertTrue(app.staticTexts["Consejos"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Ventila Pasillo'")).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'junto a la calefacción activa'")).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Aviso de helada (-1 °C)'")).firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Sugerencia: mover a Terraza'")).firstMatch.exists)

        // Acción rápida "Hecho" en ventilación y "Mover a Terraza" en consejo de reubicación
        let ventilateDone = app.buttons["Marcar ventilación de Pasillo como hecha"]
        XCTAssertTrue(ventilateDone.waitForExistence(timeout: 3))
        ventilateDone.tap()
        XCTAssertFalse(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Ventila Pasillo'")).firstMatch.waitForExistence(timeout: 2))

        let quickMove = app.buttons["Mover a Terraza"]
        XCTAssertTrue(quickMove.waitForExistence(timeout: 3))
        quickMove.tap()
        XCTAssertFalse(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Sugerencia: mover a Terraza'")).firstMatch.waitForExistence(timeout: 2))

        // 4. Ajustes: verificar exportación y borrar todos los datos (#29 local, #30)
        app.buttons["savia_tab_ajustes"].tap()
        XCTAssertTrue(app.buttons["Exportar mis datos"].waitForExistence(timeout: 5))
        app.buttons["Borrar todos mis datos"].tap()

        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Borrar todo"].tap()

        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_casa"].tap()
        XCTAssertTrue(app.buttons["Crear mi casa"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func addManualPlant(speciesChip: String?, customSpecies: String?, roomName: String, climateAccessibilityLabel: String? = nil) {
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        XCTAssertTrue(app.buttons["Añadir planta"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Añadir planta"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Escribir especie a mano"].waitForExistence(timeout: 5))
        app.buttons["Escribir especie a mano"].tap()

        if let speciesChip {
            if speciesChip.contains("Romero") {
                let field = app.textFields["Nombre de la especie"]
                field.tap()
                field.typeText("Romero\n")
            }
            app.buttons[speciesChip].tap()
        } else if let customSpecies {
            let field = app.textFields["Nombre de la especie"]
            field.tap()
            field.typeText("\(customSpecies)\n")
        }

        app.buttons["Estancia: \(roomName)"].tap()
        if let climateAccessibilityLabel {
            let climateButton = app.buttons[climateAccessibilityLabel]
            XCTAssertTrue(climateButton.waitForExistence(timeout: 3))
            climateButton.tap()
        }
        app.buttons["Guardar planta"].tap()
        XCTAssertFalse(app.navigationBars["Añadir planta"].waitForExistence(timeout: 2))
    }
}
