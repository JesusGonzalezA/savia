#if canImport(SwiftData)
import Adapters
import Domain
import Foundation
import Testing

@Suite("#21 Persistencia local con SwiftData")
struct SwiftDataRepositoryTests {
    @Test("Ciclo completo CRUD de casa, estancias y plantas con fechas de riego")
    func fullCRUDLifecycle() async throws {
        let repo = try SwiftDataGardenRepository.makeInMemoryForTesting()
        #expect(await repo.fetchHouse() == nil)

        let madrid = try ApproximateLocation(exactLatitude: 40.41678, exactLongitude: -3.70379, zoneLabel: "Madrid")
        let house = try House(name: "Mi piso", location: madrid)
        try await repo.createHouse(house)
        #expect(await repo.fetchHouse()?.name == "Mi piso")

        let terraza = try Room(
            name: "Terraza",
            placement: .outdoor,
            orientation: .south,
            skyObstruction: .openSky,
            hasRetractableAwning: true,
            isAwningDeployed: true
        )
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            orientation: .south,
            skyObstruction: .openSky,
            hasHeating: true,
            hasHeatPump: true,
            shadedByRoomID: terraza.id,
            heatingTemperatureCelsius: 23,
            coolingTemperatureCelsius: 25
        )
        try await repo.addRoom(terraza)
        try await repo.addRoom(salon)

        let storedSalon = try #require(await repo.fetchRooms().first { $0.id == salon.id })
        #expect(storedSalon.skyObstruction == .openSky)
        #expect(storedSalon.hasHeatPump == true)
        #expect(storedSalon.shadedByRoomID == terraza.id)
        #expect(storedSalon.heatingTemperatureCelsius == 23)
        #expect(storedSalon.coolingTemperatureCelsius == 25)

        let duplicate = try Room(name: "salón", placement: .indoor)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicate)
        }

        let now = Date()
        let next = WateringEngine.nextWateringDate(from: now, intervalDays: 7)
        var moni = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Moni",
            roomID: salon.id,
            lightExposure: .windowSill,
            lightCalibration: .brighter,
            climateExposure: .nearHeating,
            size: .large,
            hasDrainageSaucer: true,
            lastFertilizedAt: now,
            lastPreventiveTreatmentAt: now
        )
        try await repo.addPlant(moni)

        moni.lastWateredAt = now
        moni.nextWateringDate = next
        try await repo.updatePlant(moni)

        let stored = try #require(await repo.fetchPlants(inRoom: salon.id).first)
        #expect(stored.nickname == "Moni")
        #expect(stored.lastWateredAt != nil)
        #expect(stored.nextWateringDate != nil)
        #expect(stored.lightExposure == .windowSill)
        #expect(stored.lightCalibration == .brighter)
        #expect(stored.climateExposure == .nearHeating)
        #expect(stored.size == .large)
        #expect(stored.hasDrainageSaucer == true)
        #expect(stored.lastFertilizedAt != nil)
        #expect(stored.lastPreventiveTreatmentAt != nil)

        try await repo.deleteRoom(id: salon.id, strategy: .movePlants(toRoom: terraza.id))
        #expect(await repo.fetchRooms().count == 1)
        let movedPlant = try #require(await repo.fetchPlants(inRoom: terraza.id).first)
        #expect(movedPlant.lightExposure == .outdoorFullSky)
        #expect(movedPlant.climateExposure == .away)

        let diagResult = DiagnosisResult(
            primaryHypothesis: "Probable exceso de riego",
            confidence: 0.86,
            severity: .medium,
            actionSteps: ["Espaciar riego"],
            suggestedIntervalDays: 10
        )
        var diag = DiagnosisRecord(plantID: moni.id, symptoms: [.yellowLeaves], result: diagResult, followUpDate: now)
        try await repo.saveDiagnosis(diag)
        #expect(await repo.fetchDiagnoses(forPlant: moni.id).count == 1)

        diag.isResolved = true
        try await repo.updateDiagnosis(diag)
        #expect(await repo.fetchDiagnoses(forPlant: moni.id).first?.isResolved == true)

        let cachedGuide = CareGuide(
            speciesScientificName: "Calathea orbifolia",
            lightSummary: "Luz filtrada",
            wateringSummary: "Cada 5 días",
            humiditySummary: "Alta (65 %)",
            temperatureSummary: "18–25 °C",
            toxicToPets: false,
            source: .cachedAI
        )
        try await repo.saveCareGuide(cachedGuide)
        let fetchedGuide = await repo.fetchCareGuide(forScientificName: "calathea orbifolia")
        #expect(fetchedGuide == cachedGuide)

        await repo.deleteHouse()
        #expect(await repo.fetchHouse() == nil)
        #expect(await repo.fetchRooms().isEmpty)
        #expect(await repo.fetchPlants(inRoom: nil).isEmpty)
        #expect(await repo.fetchDiagnoses(forPlant: nil).isEmpty)
        #expect(await repo.fetchCareGuide(forScientificName: "Calathea orbifolia") == nil)
    }

    @Test("Lista de deseos persiste, deduplica por especie y se borra en SwiftData (@REQ-053)")
    func wishlistPersistenceLifecycle() async throws {
        let repo = try SwiftDataGardenRepository.makeInMemoryForTesting()
        let species = try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán")
        let other = try Species(scientificName: "Salvia rosmarinus", commonName: "Romero")

        let first = WishlistItem(species: species, note: "Vivero sur", createdAt: Date(timeIntervalSince1970: 100))
        try await repo.saveWishlistItem(first)
        try await repo.saveWishlistItem(WishlistItem(species: species, photoData: Data([0xAA, 0xBB]), note: "Actualizada", createdAt: Date(timeIntervalSince1970: 200)))
        try await repo.saveWishlistItem(WishlistItem(species: other, createdAt: Date(timeIntervalSince1970: 300)))

        var items = await repo.fetchWishlist()
        #expect(items.count == 2)
        #expect(items.first?.species.scientificName == "Salvia rosmarinus")
        let savedMonstera = try #require(items.first { $0.species.scientificName == "Monstera deliciosa" })
        #expect(savedMonstera.id == first.id)
        #expect(savedMonstera.photoData == Data([0xAA, 0xBB]))
        #expect(savedMonstera.note == "Actualizada")

        await repo.deleteWishlistItem(id: savedMonstera.id)
        items = await repo.fetchWishlist()
        #expect(items.count == 1)

        await repo.deleteAllWishlist()
        #expect(await repo.fetchWishlist().isEmpty)

        try await repo.markSpeciesDiscovered("Lavandula angustifolia")
        try await repo.markSpeciesDiscovered("lavandula ANGUSTIFOLIA")
        #expect(await repo.fetchDiscoveredSpeciesKeys() == ["lavandula angustifolia"])
        await repo.clearDiscoveredSpecies()
        #expect(await repo.fetchDiscoveredSpeciesKeys().isEmpty)
    }
}
#endif
