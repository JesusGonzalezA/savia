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

        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .bright, hasHeating: true)
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        try await repo.addRoom(salon)
        try await repo.addRoom(terraza)

        let duplicate = try Room(name: "salón", placement: .indoor, lightLevel: .medium)
        await #expect(throws: RoomValidationError.duplicateName(existing: "Salón")) {
            try await repo.addRoom(duplicate)
        }

        let now = Date()
        let next = WateringEngine.nextWateringDate(from: now, intervalDays: 7)
        var moni = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Moni",
            roomID: salon.id
        )
        try await repo.addPlant(moni)

        moni.lastWateredAt = now
        moni.nextWateringDate = next
        try await repo.updatePlant(moni)

        let stored = try #require(await repo.fetchPlants(inRoom: salon.id).first)
        #expect(stored.nickname == "Moni")
        #expect(stored.lastWateredAt != nil)
        #expect(stored.nextWateringDate != nil)

        try await repo.deleteRoom(id: salon.id, strategy: .movePlants(toRoom: terraza.id))
        #expect(await repo.fetchRooms().count == 1)
        #expect(await repo.fetchPlants(inRoom: terraza.id).count == 1)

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

        await repo.deleteHouse()
        #expect(await repo.fetchHouse() == nil)
        #expect(await repo.fetchRooms().isEmpty)
        #expect(await repo.fetchPlants(inRoom: nil).isEmpty)
        #expect(await repo.fetchDiagnoses(forPlant: nil).isEmpty)
    }
}
#endif
