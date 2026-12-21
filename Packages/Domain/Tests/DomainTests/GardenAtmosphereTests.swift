import Foundation
import Testing
@testable import Domain

@Suite("Atmósfera viva: estación, hora del día y fase lunar")
struct GardenAtmosphereTests {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    @Test("Clasifica correctamente todos los momentos del día", arguments: [
        (6, TimeOfDay.dawn),
        (8, TimeOfDay.dawn),
        (9, TimeOfDay.morning),
        (12, TimeOfDay.morning),
        (13, TimeOfDay.afternoon),
        (17, TimeOfDay.afternoon),
        (18, TimeOfDay.dusk),
        (20, TimeOfDay.dusk),
        (21, TimeOfDay.night),
        (2, TimeOfDay.night),
    ])
    func timeOfDayClassification(hour: Int, expected: TimeOfDay) {
        #expect(TimeOfDay.from(hour: hour) == expected)
    }

    @Test("Calcula correctamente luna nueva y luna llena astronómicas")
    func moonPhaseMatchesKnownAstronomicalDates() {
        let cal = utcCalendar
        // Luna nueva de referencia: 2000-01-06 18:14 UTC
        let newMoonDate = cal.date(from: DateComponents(year: 2000, month: 1, day: 6, hour: 18, minute: 14))!
        let newMoon = MoonInfo.calculate(for: newMoonDate)
        #expect(newMoon.phase == .newMoon)
        #expect(newMoon.illuminationPercent <= 2)

        // ~14.765 días después es luna llena
        let fullMoonDate = newMoonDate.addingTimeInterval((MoonInfo.synodicMonthDays / 2.0) * 86_400.0)
        let fullMoon = MoonInfo.calculate(for: fullMoonDate)
        #expect(fullMoon.phase == .fullMoon)
        #expect(fullMoon.illuminationPercent >= 98)
    }

    @Test("GardenAtmosphere combina estación según hemisferio, hora y luna")
    func atmosphereRespectsHemisphereAndHour() {
        let cal = utcCalendar
        let decNight = cal.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 22))!

        let north = GardenAtmosphere.current(date: decNight, latitude: 40.42, calendar: cal)
        #expect(north.season == .winter)
        #expect(north.seasonDisplayName == "Invierno")
        #expect(north.timeOfDay == .night)

        let south = GardenAtmosphere.current(date: decNight, latitude: -34.6, calendar: cal)
        #expect(south.season == .summer)
        #expect(south.seasonDisplayName == "Verano")
    }
}
