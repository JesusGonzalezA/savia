import XCTest

final class DoctorFlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UITEST_MODE", "UITEST_DUE_FOLLOWUP"]
        app.launch()
    }

    @MainActor
    func testDoctorFourStepFlowWateringAdjustmentAndFollowUp() {
        setupHouseRoomAndPlant()

        // Abrir ficha de Monsti y lanzar Doctor (@REQ-120)
        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        let monstiRow = app.buttons["Monsti, Monstera deliciosa, en Salón"]
        XCTAssertTrue(monstiRow.waitForExistence(timeout: 5))
        monstiRow.tap()

        let doctorButton = app.buttons["¿Qué le pasa?"]
        XCTAssertTrue(doctorButton.waitForExistence(timeout: 5))
        doctorButton.tap()

        // Paso 1: sin síntomas no se puede continuar
        let nextToPhotos = app.buttons["Continuar a fotos"]
        XCTAssertTrue(nextToPhotos.waitForExistence(timeout: 5))
        XCTAssertFalse(nextToPhotos.isEnabled)

        let yellowLeaves = app.buttons.containing(NSPredicate(format: "label CONTAINS 'Hojas amarillas'")).firstMatch
        yellowLeaves.tap()
        let noteField = app.textFields["Nota opcional"]
        noteField.tap()
        noteField.typeText("Desde hace 4 días\n")
        XCTAssertTrue(nextToPhotos.isEnabled)
        nextToPhotos.tap()

        // Paso 2: sin fotos no se puede analizar; añadir 2 fotos y analizar
        let analyzeDisabled = app.buttons["Analizar (0/3)"]
        XCTAssertTrue(analyzeDisabled.waitForExistence(timeout: 5))
        XCTAssertFalse(analyzeDisabled.isEnabled)

        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Plano general'")).firstMatch.tap()
        app.buttons.containing(NSPredicate(format: "label CONTAINS 'Hoja de cerca'")).firstMatch.tap()

        let analyzeButton = app.buttons["Analizar (2/3)"]
        XCTAssertTrue(analyzeButton.isEnabled)
        analyzeButton.tap()

        // Paso 3: verificar diagnóstico, aviso orientativo y aplicar ajuste de riego (@REQ-121)
        XCTAssertTrue(app.staticTexts["Probable exceso de riego"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS 'Diagnóstico orientativo'")).firstMatch.exists)
        app.buttons["Aplicar ajuste"].tap()
        app.buttons["Programar seguimiento"].tap()

        // Paso 4: elegir 5 días y guardar
        XCTAssertTrue(app.buttons["5 días"].waitForExistence(timeout: 5))
        app.buttons["5 días"].tap()
        app.buttons["Guardar seguimiento"].tap()

        // Verificar historial en la ficha de Monsti
        XCTAssertTrue(app.staticTexts["Historial de salud"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Probable exceso de riego"].exists)

        // Ir a Hoy y resolver seguimiento (@REQ-122)
        app.buttons["savia_tab_hoy"].tap()
        let reviewButton = app.buttons["Revisar seguimiento de Monsti"]
        XCTAssertTrue(reviewButton.waitForExistence(timeout: 5))
        reviewButton.tap()

        let addControlPhoto = app.buttons["Añadir foto de control"]
        XCTAssertTrue(addControlPhoto.waitForExistence(timeout: 5))
        addControlPhoto.tap()

        app.buttons["Está recuperada"].tap()
        XCTAssertFalse(reviewButton.waitForExistence(timeout: 2))
    }

    @MainActor
    private func setupHouseRoomAndPlant() {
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

        XCTAssertTrue(app.buttons["Añadir estancia"].waitForExistence(timeout: 5))
        app.buttons["Añadir estancia"].tap()
        let roomName = app.textFields["Nombre de la estancia"]
        XCTAssertTrue(roomName.waitForExistence(timeout: 5))
        roomName.tap()
        roomName.typeText("Salón\n")
        app.buttons["Guardar estancia"].tap()
        XCTAssertTrue(app.buttons["Salón, interior, calle o edificios enfrente, 0 plantas"].waitForExistence(timeout: 5))

        app.buttons["savia_tab_jardin"].tap()
        app.buttons["garden_section_plantas"].tap()
        XCTAssertTrue(app.buttons["Añadir planta"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Añadir planta"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Escribir especie a mano"].waitForExistence(timeout: 5))
        app.buttons["Escribir especie a mano"].tap()
        app.buttons["Monstera deliciosa (Costilla de Adán)"].tap()
        let nickname = app.textFields["Apodo de la planta"]
        nickname.tap()
        nickname.typeText("Monsti\n")
        app.buttons["Estancia: Salón"].tap()
        app.buttons["Guardar planta"].tap()
        XCTAssertFalse(app.navigationBars["Añadir planta"].waitForExistence(timeout: 2))
    }
}
