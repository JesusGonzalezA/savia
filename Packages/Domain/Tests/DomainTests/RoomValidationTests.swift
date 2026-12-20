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
            lightLevel: .bright,
            orientation: .south,
            hasHeating: true
        )
        try await repo.addRoom(salon)
        return repo
    }

    @Test("El nombre de la estancia es obligatorio")
    func nameIsRequired() {
        for invalidName in ["", "   "] {
            #expect(throws: RoomValidationError.emptyName) {
                try Room(name: invalidName, placement: .indoor, lightLevel: .medium)
            }
        }
    }

    @Test("No puede haber dos estancias con el mismo nombre en la casa (sin distinguir mayúsculas ni tildes)")
    func duplicateNameIsRejected() async throws {
        let repo = try await setupRepoWithSalon()
        let duplicate = try Room(name: "salón", placement: .indoor, lightLevel: .medium)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicate)
        }

        let duplicateNoAccent = try Room(name: "SALON", placement: .indoor, lightLevel: .medium)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicateNoAccent)
        }
    }

    @Test("El nombre tiene un máximo de 30 caracteres")
    func enforcesMaxLength() throws {
        let valid30 = String(repeating: "e", count: 30)
        let room = try Room(name: valid30, placement: .indoor, lightLevel: .medium)
        #expect(room.name.count == 30)

        let tooLong = String(repeating: "e", count: 31)
        #expect(throws: RoomValidationError.nameTooLong(max: 30)) {
            try Room(name: tooLong, placement: .indoor, lightLevel: .medium)
        }
    }

    @Test("Interior o exterior y nivel de luz son obligatorios al validar borrador")
    func placementAndLightAreRequired() {
        let missing = RoomDraft(name: "Cocina", placement: nil, lightLevel: nil).missingRequiredFields()
        #expect(missing.contains(.placement))
        #expect(missing.contains(.lightLevel))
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

    @Test("Las estancias exteriores no tienen calefacción, aire acondicionado ni ventana")
    func outdoorClearsIndoorFeatures() throws {
        var kitchen = try Room(
            name: "Cocina",
            placement: .indoor,
            lightLevel: .medium,
            hasAirConditioning: true,
            hasHeating: true,
            hasOpenableWindow: true
        )
        kitchen.setPlacement(.outdoor)
        #expect(kitchen.placement == .outdoor)
        #expect(kitchen.hasAirConditioning == false)
        #expect(kitchen.hasHeating == false)
        #expect(kitchen.hasOpenableWindow == false)
    }

    @Test("Valores de humedad percibida", arguments: [
        (PerceivedHumidity.dry, "Seca"),
        (PerceivedHumidity.normal, "Normal"),
        (PerceivedHumidity.humid, "Húmeda"),
        (PerceivedHumidity.unspecified, "Sin indicar"),
    ])
    func perceivedHumidityDisplayNames(humidity: PerceivedHumidity, expected: String) throws {
        let bath = try Room(
            name: "Baño",
            placement: .indoor,
            lightLevel: .low,
            perceivedHumidity: humidity
        )
        #expect(bath.perceivedHumidity.displayName == expected)
    }

    @Test("Resumen legible y explicación de niveles de luz (@REQ-020)")
    func summaryTextAndLightHelp() throws {
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            lightLevel: .bright,
            orientation: .south
        )
        #expect(salon.summaryText == "Interior · Sur · Mucha luz")
        #expect(LightLevel.low.helpExplanation == "Lejos de la ventana, se necesita luz para leer")
        #expect(LightLevel.medium.helpExplanation == "Claridad todo el día, pero el sol no llega directo")
        #expect(LightLevel.bright.helpExplanation == "Junto a una ventana muy luminosa")
        #expect(LightLevel.directSun.helpExplanation == "El sol da de lleno varias horas al día")
    }

    @Test("Editar estancia actualiza datos manteniendo sus plantas y rechaza nombres duplicados (@REQ-022)")
    func updateRoomKeepsPlantsAndChecksDuplicates() async throws {
        let repo = try await setupRepoWithSalon()
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun, orientation: .southwest)
        try await repo.addRoom(terraza)

        let rooms = await repo.fetchRooms()
        let originalSalon = try #require(rooms.first { $0.name == "Salón" })
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: originalSalon.id)
        try await repo.addPlant(monstera)

        var renamed = originalSalon
        renamed.name = "Salón comedor"
        renamed.lightLevel = .medium
        try await repo.updateRoom(renamed)

        let updatedRooms = await repo.fetchRooms()
        let storedSalon = try #require(updatedRooms.first { $0.id == originalSalon.id })
        #expect(storedSalon.name == "Salón comedor")
        #expect(storedSalon.summaryText == "Interior · Sur · Luz media")
        #expect((await repo.fetchPlants(inRoom: storedSalon.id)).count == 1)

        // Permite guardar con su propio nombre (sin colisionar consigo misma).
        var sameName = storedSalon
        sameName.lightLevel = .low
        try await repo.updateRoom(sameName)
        #expect((await repo.fetchRooms().first { $0.id == originalSalon.id })?.lightLevel == .low)

        // Rechaza renombrar con el nombre de otra estancia.
        var colliding = storedSalon
        colliding.name = "terraza"
        await #expect(throws: RoomValidationError.duplicateName(existing: "Terraza")) {
            try await repo.updateRoom(colliding)
        }
    }
}
