import Foundation
import Testing
@testable import Domain

@Suite("@REQ-120 @REQ-121 @REQ-122 Doctor de plantas y seguimiento")
struct PlantDoctorTests {
    private func makeSanitizedPhoto() throws -> SanitizedPhoto {
        let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        return try JPEGMetadataStripper().stripMetadata(from: jpeg)
    }

    @Test("DiagnosisRequest exige al menos 1 síntoma y entre 1 y 3 fotos limpias (@REQ-120)")
    func validatesSymptomsAndPhotoCount() throws {
        let photo = try makeSanitizedPhoto()

        #expect(throws: DiagnosisValidationError.noSymptoms) {
            try DiagnosisRequest(speciesScientificName: "Monstera deliciosa", symptoms: [], photos: [photo])
        }
        #expect(throws: DiagnosisValidationError.invalidPhotoCount) {
            try DiagnosisRequest(speciesScientificName: "Monstera deliciosa", symptoms: [.yellowLeaves], photos: [])
        }
        #expect(throws: DiagnosisValidationError.invalidPhotoCount) {
            try DiagnosisRequest(
                speciesScientificName: "Monstera deliciosa",
                symptoms: [.yellowLeaves],
                photos: [photo, photo, photo, photo]
            )
        }

        let valid = try DiagnosisRequest(
            speciesScientificName: "Monstera deliciosa",
            symptoms: [.yellowLeaves, .brownSpots],
            note: "  Desde hace 4 días  ",
            photos: [photo, photo]
        )
        #expect(valid.note == "Desde hace 4 días")
        #expect(valid.photos.count == 2)
    }

    @Test("DiagnosisAdvisor solo devuelve seguimientos pendientes no resueltos con fecha igual o anterior a hoy (@REQ-122)")
    func dueFollowUpsFiltersResolvedAndFuture() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 20))!
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        let result = DiagnosisResult(
            primaryHypothesis: "Exceso de riego",
            confidence: 0.86,
            severity: .medium,
            actionSteps: ["Espaciar el riego"],
            suggestedIntervalDays: 10,
            suggestedFollowUpDays: 5
        )
        let plantID = UUID()

        let due = DiagnosisRecord(plantID: plantID, symptoms: [.yellowLeaves], result: result, followUpDate: yesterday, isResolved: false)
        let resolved = DiagnosisRecord(plantID: plantID, symptoms: [.yellowLeaves], result: result, followUpDate: yesterday, isResolved: true)
        let future = DiagnosisRecord(plantID: plantID, symptoms: [.yellowLeaves], result: result, followUpDate: tomorrow, isResolved: false)

        let pending = DiagnosisAdvisor.dueFollowUps(diagnoses: [due, resolved, future], now: today, calendar: calendar)
        #expect(pending.map(\.id) == [due.id])
    }

    @Test("Guardar, actualizar y borrar en cascada diagnósticos en InMemoryGardenRepository")
    func repositoryPersistsAndCascadesDiagnoses() async throws {
        let repo = InMemoryGardenRepository()
        let location = try ApproximateLocation(exactLatitude: 40.42, exactLongitude: -3.70, zoneLabel: "Madrid")
        try await repo.createHouse(try House(name: "Mi piso", location: location))
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .bright)
        try await repo.addRoom(salon)
        let moni = try Plant(species: try Species(scientificName: "Monstera deliciosa"), nickname: "Moni", roomID: salon.id)
        try await repo.addPlant(moni)

        let result = DiagnosisResult(
            primaryHypothesis: "Exceso de riego",
            confidence: 0.86,
            severity: .medium,
            actionSteps: ["Revisar drenaje"],
            suggestedIntervalDays: 10
        )
        var record = DiagnosisRecord(plantID: moni.id, symptoms: [.yellowLeaves], result: result)
        try await repo.saveDiagnosis(record)
        #expect(await repo.fetchDiagnoses(forPlant: moni.id).count == 1)

        record.isResolved = true
        try await repo.updateDiagnosis(record)
        #expect(await repo.fetchDiagnoses(forPlant: moni.id).first?.isResolved == true)

        await repo.deletePlant(id: moni.id)
        #expect(await repo.fetchDiagnoses(forPlant: nil).isEmpty)
    }
}
