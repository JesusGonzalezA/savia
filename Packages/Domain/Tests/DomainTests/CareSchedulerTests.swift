import Foundation
import Testing
@testable import Domain

@Suite("@REQ-102 Abono, fertilización y preventivo antiplagas")
struct CareSchedulerTests {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    @Test("En invierno se indica reposo invernal sin abono hasta primavera")
    func winterRestForFertilization() throws {
        let cal = utcCalendar
        let winter = cal.date(from: DateComponents(year: 2026, month: 1, day: 15))!
        let salon = try Room(name: "Salón", placement: .indoor)
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id)

        let status = CareScheduler.status(for: monstera, in: salon, now: winter, latitude: 40.42, calendar: cal)
        #expect(status.nextFertilizeDate == nil)
        #expect(status.fertilizeSummary.contains("reposo invernal"))
    }

    @Test("En primavera o verano las plantas de riego frecuente abonan cada 15 días y cactus cada 30")
    func springSummerFertilizeIntervals() throws {
        let cal = utcCalendar
        let spring = cal.date(from: DateComponents(year: 2026, month: 5, day: 1))!
        let salon = try Room(name: "Salón", placement: .indoor)
        let monstera = try Plant(
            species: try Species(scientificName: "Monstera deliciosa"),
            roomID: salon.id,
            lastFertilizedAt: spring
        )
        let cactus = try Plant(
            species: try Species(scientificName: "Opuntia ficus-indica"),
            roomID: salon.id,
            lastFertilizedAt: spring
        )

        let mStatus = CareScheduler.status(for: monstera, in: salon, now: spring, latitude: 40.42, calendar: cal)
        let cStatus = CareScheduler.status(for: cactus, in: salon, now: spring, latitude: 40.42, calendar: cal)
        #expect(mStatus.nextFertilizeDate == cal.date(byAdding: .day, value: 15, to: spring))
        #expect(cStatus.nextFertilizeDate == cal.date(byAdding: .day, value: 30, to: spring))
    }

    @Test("Preventivo antiplagas es más frecuente en exterior en verano que en interior")
    func pestPreventionFrequency() throws {
        let cal = utcCalendar
        let summer = cal.date(from: DateComponents(year: 2026, month: 7, day: 1))!
        let salon = try Room(name: "Salón", placement: .indoor)
        let terraza = try Room(name: "Terraza", placement: .outdoor)
        let indoorPlant = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id, lastPreventiveTreatmentAt: summer)
        let outdoorPlant = try Plant(species: try Species(scientificName: "Salvia rosmarinus"), roomID: terraza.id, lastPreventiveTreatmentAt: summer)

        let iStatus = CareScheduler.status(for: indoorPlant, in: salon, now: summer, latitude: 40.42, calendar: cal)
        let oStatus = CareScheduler.status(for: outdoorPlant, in: terraza, now: summer, latitude: 40.42, calendar: cal)
        #expect(oStatus.nextPreventiveDate < iStatus.nextPreventiveDate)

        let due = CareScheduler.dueRecommendations(plants: [indoorPlant, outdoorPlant], rooms: [salon, terraza], now: summer, latitude: 40.42, calendar: cal)
        #expect(due.filter { $0.kind == .pestPrevention }.isEmpty)
    }

    @Test("dueRecommendations devuelve acciones vencidas o de hoy")
    func dueRecommendationsIncludesOverdueAndToday() throws {
        let cal = utcCalendar
        let spring = cal.date(from: DateComponents(year: 2026, month: 5, day: 20))!
        let salon = try Room(name: "Salón", placement: .indoor)
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), nickname: "Moni", roomID: salon.id)

        let due = CareScheduler.dueRecommendations(plants: [monstera], rooms: [salon], now: spring, latitude: 40.42, calendar: cal)
        #expect(due.contains { $0.kind == .fertilize && $0.plantID == monstera.id })
        #expect(due.contains { $0.kind == .pestPrevention && $0.plantID == monstera.id })
    }
}
