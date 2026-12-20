import Foundation
import Testing
@testable import Domain

@Suite("@REQ-100 @REQ-101 Motor de cálculo de riego")
struct WateringEngineTests {
    private let mildWeather = DailyWeatherSummary(
        temperatureCelsius: 20,
        expectedRainMillimetersTomorrow: 0,
        evapotranspirationMillimeters: 3.0
    )

    @Test("Cada especie tiene su propio ritmo y cantidad base")
    func speciesDetermineBaseFrequencyAndAmount() throws {
        let room = try Room(name: "Salón", placement: .indoor, lightLevel: .medium)
        let monstera = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: mildWeather)
        let cactus = WateringEngine.calculate(profile: .cactus, room: room, season: .spring, weather: mildWeather)

        #expect(monstera.intervalDays < cactus.intervalDays)
        #expect(monstera.amountMilliliters > cactus.amountMilliliters)
    }

    @Test("Exterior y sol directo aceleran la necesidad de riego")
    func outdoorAndDirectSunAccelerateWatering() throws {
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .medium)
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)

        let indoor = WateringEngine.calculate(profile: .rosemary, room: salon, season: .spring, weather: mildWeather)
        let outdoor = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .spring, weather: mildWeather)

        #expect(outdoor.intervalDays < indoor.intervalDays)
        #expect(outdoor.amountMilliliters > indoor.amountMilliliters)
    }

    @Test("Calefacción en invierno o aire en verano acortan el intervalo interior")
    func indoorClimateControlShortensInterval() throws {
        let plain = try Room(name: "Salón", placement: .indoor, lightLevel: .medium)
        let heated = try Room(name: "Salón", placement: .indoor, lightLevel: .medium, hasHeating: true)
        let cooled = try Room(name: "Salón", placement: .indoor, lightLevel: .medium, hasAirConditioning: true)

        let winterPlain = WateringEngine.calculate(profile: .monstera, room: plain, season: .winter, weather: mildWeather)
        let winterHeated = WateringEngine.calculate(profile: .monstera, room: heated, season: .winter, weather: mildWeather)
        #expect(winterHeated.intervalDays < winterPlain.intervalDays)

        let summerPlain = WateringEngine.calculate(profile: .monstera, room: plain, season: .summer, weather: mildWeather)
        let summerCooled = WateringEngine.calculate(profile: .monstera, room: cooled, season: .summer, weather: mildWeather)
        #expect(summerCooled.intervalDays < summerPlain.intervalDays)
    }

    @Test("ET₀ alta aumenta el riego y ET₀ baja lo reduce en exterior")
    func evapotranspirationAdjustsOutdoorWatering() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        let highET = DailyWeatherSummary(temperatureCelsius: 34, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 6.5)
        let lowET = DailyWeatherSummary(temperatureCelsius: 8, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 1.0)

        let summerPlan = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .summer, weather: highET)
        let winterPlan = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .winter, weather: lowET)

        #expect(summerPlan.intervalDays < winterPlan.intervalDays)
        #expect(summerPlan.amountMilliliters > winterPlan.amountMilliliters)
    }

    @Test("Posponer por lluvia solo en exterior con lluvia suficiente")
    func rainPostponesOnlyOutdoorWithSufficientRain() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .medium)

        let heavyRain = DailyWeatherSummary(temperatureCelsius: 14, expectedRainMillimetersTomorrow: 8.0, evapotranspirationMillimeters: 2.0)
        let drizzle = DailyWeatherSummary(temperatureCelsius: 14, expectedRainMillimetersTomorrow: 1.0, evapotranspirationMillimeters: 2.0)

        let outdoorRain = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .autumn, weather: heavyRain)
        #expect(outdoorRain.postponedForRain == true)
        #expect(outdoorRain.postponeReason == "Previsión de lluvia")
        #expect(outdoorRain.postponeDays >= 2)

        let outdoorDrizzle = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .autumn, weather: drizzle)
        #expect(outdoorDrizzle.postponedForRain == false)

        let indoorRain = WateringEngine.calculate(profile: .monstera, room: salon, season: .autumn, weather: heavyRain)
        #expect(indoorRain.postponedForRain == false)
    }

    @Test("Al registrar un riego se calcula la siguiente fecha sumando el intervalo")
    func nextWateringDateAddsIntervalDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 20))!
        let next = WateringEngine.nextWateringDate(from: today, intervalDays: 7, calendar: calendar)
        let expected = calendar.date(from: DateComponents(year: 2026, month: 12, day: 27))!
        #expect(next == expected)
    }
}
