import Domain
import Foundation
import Testing

@Suite("@REQ-100 Aprendizaje adaptativo de riego (modelo bayesiano e histórico)")
struct AdaptiveWateringTests {
    private let plantID = UUID()
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    @Test("Sin historial previo devuelve multiplicador neutro 1.0 y confianza 0")
    func neutralWhenEmpty() {
        let adjustment = AdaptiveWateringLearner.estimate(from: [])
        #expect(adjustment.intervalMultiplier == 1.0)
        #expect(adjustment.amountMultiplier == 1.0)
        #expect(adjustment.confidence == 0.0)
        #expect(adjustment.sampleCount == 0)
    }

    @Test("Feedback 'Menos riego' y sustrato húmedo espacian el intervalo y reducen mililitros")
    func lessWaterAndWetSubstrateSpaceOutWatering() throws {
        let events: [WateringHistoryEvent] = [
            WateringHistoryEvent(plantID: plantID, date: now, kind: .feedbackNeedsLess),
            WateringHistoryEvent(plantID: plantID, date: now.addingTimeInterval(-86_400 * 3), kind: .substrateWet),
            WateringHistoryEvent(plantID: plantID, date: now.addingTimeInterval(-86_400 * 6), kind: .substrateSlightlyMoist),
        ]
        let adjustment = AdaptiveWateringLearner.estimate(from: events)
        #expect(adjustment.intervalMultiplier > 1.12)
        #expect(adjustment.amountMultiplier < 0.96)
        #expect(adjustment.confidence > 0.4)

        let room = try Room(name: "Salón", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let weather = DailyWeatherSummary(temperatureCelsius: 20, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 3.0)
        let base = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: weather)
        let adapted = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: weather, adaptiveAdjustment: adjustment)

        #expect(adapted.intervalDays > base.intervalDays)
        #expect(adapted.amountMilliliters <= base.amountMilliliters)
    }

    @Test("Feedback 'Más riego' acorta el intervalo y aumenta ligeramente los mililitros")
    func moreWaterShortensInterval() throws {
        let events: [WateringHistoryEvent] = [
            WateringHistoryEvent(plantID: plantID, date: now, kind: .feedbackNeedsMore),
            WateringHistoryEvent(plantID: plantID, date: now.addingTimeInterval(-86_400 * 4), kind: .feedbackNeedsMore),
        ]
        let adjustment = AdaptiveWateringLearner.estimate(from: events)
        #expect(adjustment.intervalMultiplier < 0.92)
        #expect(adjustment.amountMultiplier > 1.04)

        let room = try Room(name: "Salón", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let weather = DailyWeatherSummary(temperatureCelsius: 20, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 3.0)
        let base = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: weather)
        let adapted = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: weather, adaptiveAdjustment: adjustment)

        #expect(adapted.intervalDays < base.intervalDays)
        #expect(adapted.amountMilliliters >= base.amountMilliliters)
    }

    @Test("InMemoryGardenRepository guarda y recupera histórico de riego ordenado por fecha")
    func repositoryPersistsHistory() async throws {
        let repo = InMemoryGardenRepository()
        let e1 = WateringHistoryEvent(plantID: plantID, date: now.addingTimeInterval(-3600), kind: .watered, amountMilliliters: 250, intervalDaysUsed: 7)
        let e2 = WateringHistoryEvent(plantID: plantID, date: now, kind: .feedbackNeedsLess)
        try await repo.recordWateringEvent(e1)
        try await repo.recordWateringEvent(e2)

        let fetched = await repo.fetchWateringHistory(forPlant: plantID)
        #expect(fetched.count == 2)
        #expect(fetched.first?.kind == .feedbackNeedsLess)

        let edited = WateringHistoryEvent(
            id: e1.id,
            plantID: plantID,
            date: now.addingTimeInterval(-7200),
            kind: .watered,
            amountMilliliters: 300,
            intervalDaysUsed: 7
        )
        try await repo.updateWateringEvent(edited)
        let afterUpdate = await repo.fetchWateringHistory(forPlant: plantID)
        #expect(afterUpdate.first(where: { $0.id == e1.id })?.amountMilliliters == 300)

        await repo.deleteWateringEvent(id: e1.id)
        let afterDelete = await repo.fetchWateringHistory(forPlant: plantID)
        #expect(afterDelete.count == 1)
        #expect(afterDelete.first?.id == e2.id)
    }

    @Test("completedWateringHistoryByDay agrupa riegos pasados y los marca como completados (@REQ-102)")
    func completedHistoryAppearsInCalendarByDay() throws {
        let room = try Room(name: "Salón", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let threeDaysAgo = now.addingTimeInterval(-86_400 * 3)
        let plant = try Plant(
            id: plantID,
            species: try Species(scientificName: "Monstera deliciosa"),
            nickname: "Moni",
            roomID: room.id,
            lastWateredAt: threeDaysAgo
        )
        let historyEvent = WateringHistoryEvent(
            plantID: plantID,
            date: threeDaysAgo,
            kind: .watered,
            amountMilliliters: 320,
            intervalDaysUsed: 7
        )
        let byDay = WateringEngine.completedWateringHistoryByDay(
            plants: [plant],
            rooms: [room],
            wateringHistoryByPlant: [plantID: [historyEvent]]
        )
        let calendar = Calendar(identifier: .gregorian)
        let dayKey = calendar.startOfDay(for: threeDaysAgo)
        #expect(byDay[dayKey]?.count == 1)
        #expect(byDay[dayKey]?.first?.isCompleted == true)
        #expect(byDay[dayKey]?.first?.amountMilliliters == 320)
    }
}
