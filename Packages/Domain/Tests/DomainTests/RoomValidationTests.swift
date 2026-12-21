import Foundation
import Testing
@testable import Domain

@Suite("@REQ-021 Reglas de los datos de una estancia")
struct RoomValidationTests {
    private func setupRepoWithSalon() async throws -> InMemoryGardenRepository {
        let repo = InMemoryGardenRepository()
        let location = try ApproximateLocation(exactLatitude: 40.42, exactLongitude: -3.70, zoneLabel: "Madrid")
        try await repo.createHouse(try House(name: "Mi piso", location: location))
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            orientation: .south,
            skyObstruction: .openSky,
            hasHeating: true
        )
        try await repo.addRoom(salon)
        return repo
    }

    @Test("El nombre de la estancia es obligatorio")
    func nameIsRequired() {
        for invalidName in ["", "   "] {
            #expect(throws: RoomValidationError.emptyName) {
                try Room(name: invalidName, placement: .indoor)
            }
        }
    }

    @Test("No puede haber dos estancias con el mismo nombre en la casa (sin distinguir mayúsculas ni tildes)")
    func duplicateNameIsRejected() async throws {
        let repo = try await setupRepoWithSalon()
        let duplicate = try Room(name: "salón", placement: .indoor)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicate)
        }

        let duplicateNoAccent = try Room(name: "SALON", placement: .indoor)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicateNoAccent)
        }
    }

    @Test("El nombre tiene un máximo de 30 caracteres")
    func enforcesMaxLength() throws {
        let valid30 = String(repeating: "e", count: 30)
        let room = try Room(name: valid30, placement: .indoor)
        #expect(room.name.count == 30)

        let tooLong = String(repeating: "e", count: 31)
        #expect(throws: RoomValidationError.nameTooLong(max: 30)) {
            try Room(name: tooLong, placement: .indoor)
        }
    }

    @Test("Nombre e interior o exterior son obligatorios al validar borrador")
    func nameAndPlacementAreRequired() {
        let missing = RoomDraft(name: "", placement: nil).missingRequiredFields()
        #expect(missing.contains(.name))
        #expect(missing.contains(.placement))

        let valid = RoomDraft(name: "Cocina", placement: .indoor).missingRequiredFields()
        #expect(valid.isEmpty)
    }

    @Test("Conversión de grados de la brújula a orientación", arguments: [
        (0.0, Orientation.north),
        (359.0, Orientation.north),
        (45.0, Orientation.northeast),
        (90.0, Orientation.east),
        (135.0, Orientation.southeast),
        (180.0, Orientation.south),
        (225.0, Orientation.southwest),
        (270.0, Orientation.west),
        (315.0, Orientation.northwest),
        (-90.0, Orientation.west),
    ])
    func compassHeadingConversion(degrees: Double, expected: Orientation) {
        #expect(Orientation.fromHeadingDegrees(degrees) == expected)
    }

    @Test("Orientaciones válidas y texto visible", arguments: [
        ("N", Orientation.north, "Norte"),
        ("S", Orientation.south, "Sur"),
        ("E", Orientation.east, "Este"),
        ("O", Orientation.west, "Oeste"),
        ("NE", Orientation.northeast, "Noreste"),
        ("NO", Orientation.northwest, "Noroeste"),
        ("SE", Orientation.southeast, "Sureste"),
        ("SO", Orientation.southwest, "Suroeste"),
        ("no lo sé", Orientation.unknown, "Orientación desconocida"),
    ])
    func validOrientations(code: String, expected: Orientation, displayName: String) throws {
        let parsed = try Orientation.parse(code)
        #expect(parsed == expected)
        #expect(parsed.displayName == displayName)
    }

    @Test("Combinaciones de orientación sin sentido se rechazan", arguments: [
        "Norte y Sur",
        "Este y Oeste",
    ])
    func invalidOrientationCombinations(raw: String) {
        #expect(throws: RoomValidationError.invalidOrientation) {
            try Orientation.parse(raw)
        }
    }

    @Test("Las estancias exteriores no tienen calefacción, aire acondicionado, ventana ni humedad percibida")
    func outdoorClearsIndoorFeaturesAndHumidity() throws {
        var kitchen = try Room(
            name: "Cocina",
            placement: .indoor,
            hasAirConditioning: true,
            hasHeating: true,
            hasOpenableWindow: true,
            perceivedHumidity: .dry
        )
        kitchen.setPlacement(.outdoor)
        #expect(kitchen.placement == .outdoor)
        #expect(kitchen.hasAirConditioning == false)
        #expect(kitchen.hasHeating == false)
        #expect(kitchen.hasOpenableWindow == false)
        #expect(kitchen.perceivedHumidity == .unspecified)

        let directOutdoor = try Room(
            name: "Terraza",
            placement: .outdoor,
            hasAirConditioning: true,
            hasHeating: true,
            hasOpenableWindow: true,
            perceivedHumidity: .humid
        )
        #expect(directOutdoor.hasHeating == false)
        #expect(directOutdoor.hasAirConditioning == false)
        #expect(directOutdoor.hasOpenableWindow == false)
        #expect(directOutdoor.perceivedHumidity == .unspecified)
    }

    @Test("La temperatura de climatización se limita al rango razonable")
    func climateTemperatureIsClamped() throws {
        let room = try Room(
            name: "Salón",
            placement: .indoor,
            hasAirConditioning: true,
            hasHeating: true,
            heatingTemperatureCelsius: 30,
            coolingTemperatureCelsius: 12
        )
        #expect(room.heatingTemperatureCelsius == 26)
        #expect(room.coolingTemperatureCelsius == 19)
    }

    @Test("Valores de humedad percibida en interior", arguments: [
        (PerceivedHumidity.dry, "Seca"),
        (PerceivedHumidity.normal, "Normal"),
        (PerceivedHumidity.humid, "Húmeda"),
        (PerceivedHumidity.unspecified, "Sin indicar"),
    ])
    func perceivedHumidityDisplayNames(humidity: PerceivedHumidity, expected: String) throws {
        let bath = try Room(
            name: "Baño",
            placement: .indoor,
            skyObstruction: .courtyardOrAwning,
            perceivedHumidity: humidity
        )
        #expect(bath.perceivedHumidity.displayName == expected)
    }

    @Test("Resumen legible y explicación de despeje del cielo (@REQ-020)")
    func summaryTextAndSkyObstructionHelp() throws {
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            orientation: .south,
            skyObstruction: .openSky
        )
        #expect(salon.summaryText == "Interior · Sur · Despejada")
        #expect(SkyObstruction.openSky.displayName == "Despejada")
        #expect(SkyObstruction.streetOrBuildings.displayName == "Calle o edificios enfrente")
        #expect(SkyObstruction.courtyardOrAwning.displayName == "Patio interior o toldo")
    }

    @Test("Editar estancia actualiza datos manteniendo sus plantas y rechaza nombres duplicados (@REQ-022)")
    func updateRoomKeepsPlantsAndChecksDuplicates() async throws {
        let repo = try await setupRepoWithSalon()
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .southwest, skyObstruction: .openSky)
        try await repo.addRoom(terraza)

        let rooms = await repo.fetchRooms()
        let originalSalon = try #require(rooms.first { $0.name == "Salón" })
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: originalSalon.id)
        try await repo.addPlant(monstera)

        var renamed = originalSalon
        renamed.name = "Salón comedor"
        renamed.skyObstruction = .courtyardOrAwning
        renamed.heatingTemperatureCelsius = 23
        try await repo.updateRoom(renamed)

        let updatedRooms = await repo.fetchRooms()
        let storedSalon = try #require(updatedRooms.first { $0.id == originalSalon.id })
        #expect(storedSalon.name == "Salón comedor")
        #expect(storedSalon.summaryText == "Interior · Sur · Patio interior o toldo")
        #expect(storedSalon.heatingTemperatureCelsius == 23)
        #expect((await repo.fetchPlants(inRoom: storedSalon.id)).count == 1)

        var colliding = storedSalon
        colliding.name = "terraza"
        await #expect(throws: RoomValidationError.duplicateName(existing: "Terraza")) {
            try await repo.updateRoom(colliding)
        }
    }

    @Test("Mover planta entre interior y exterior ajusta su exposición y climatización (@REQ-044)")
    func movingPlantResetsIncompatibleExposureAndClimate() async throws {
        let repo = try await setupRepoWithSalon()
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        try await repo.addRoom(terraza)
        let salon = try #require(await repo.fetchRooms().first { $0.name == "Salón" })

        let monstera = try Plant(
            species: try Species(scientificName: "Monstera deliciosa"),
            roomID: salon.id,
            lightExposure: .windowSill,
            lightCalibration: .brighter,
            climateExposure: .nearHeating
        )
        try await repo.addPlant(monstera)

        try await repo.movePlant(id: monstera.id, toRoom: terraza.id)
        let moved = try #require(await repo.fetchPlants(inRoom: terraza.id).first)
        #expect(moved.lightExposure == .outdoorFullSky)
        #expect(moved.climateExposure == .away)
    }
}
