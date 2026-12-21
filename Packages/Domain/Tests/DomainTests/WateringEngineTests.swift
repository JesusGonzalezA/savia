import Foundation
import Testing
@testable import Domain

@Suite("@REQ-100 @REQ-101 Motor de cálculo de riego")
struct WateringEngineTests {
    private let mildWeather = DailyWeatherSummary(
        temperatureCelsius: 18,
        minTemperatureCelsius: 14,
        maxTemperatureCelsius: 20,
        expectedRainMillimetersTomorrow: 0,
        evapotranspirationMillimeters: 3.0
    )

    private let coldWeather = DailyWeatherSummary(
        temperatureCelsius: 6,
        minTemperatureCelsius: 2,
        maxTemperatureCelsius: 10,
        expectedRainMillimetersTomorrow: 0,
        evapotranspirationMillimeters: 1.5
    )

    private let hotWeather = DailyWeatherSummary(
        temperatureCelsius: 30,
        minTemperatureCelsius: 22,
        maxTemperatureCelsius: 34,
        expectedRainMillimetersTomorrow: 0,
        evapotranspirationMillimeters: 5.5
    )

    @Test("Cada especie tiene su propio ritmo y cantidad base")
    func speciesDetermineBaseFrequencyAndAmount() throws {
        let room = try Room(name: "Salón", placement: .indoor, skyObstruction: .streetOrBuildings)
        let monstera = WateringEngine.calculate(profile: .monstera, room: room, season: .spring, weather: mildWeather)
        let cactus = WateringEngine.calculate(profile: .cactus, room: room, season: .spring, weather: mildWeather)

        #expect(monstera.intervalDays < cactus.intervalDays)
        #expect(monstera.amountMilliliters > cactus.amountMilliliters)
    }

    @Test("Exterior despejada acelera el riego frente a interior")
    func outdoorAndOpenSkyAccelerateWatering() throws {
        let salon = try Room(name: "Salón", placement: .indoor, orientation: .east, skyObstruction: .streetOrBuildings)
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)

        let indoor = WateringEngine.calculate(profile: .rosemary, room: salon, season: .spring, weather: mildWeather)
        let outdoor = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .spring, weather: mildWeather)

        #expect(outdoor.intervalDays < indoor.intervalDays)
        #expect(outdoor.amountMilliliters > indoor.amountMilliliters)
    }

    @Test("Calefacción y aire solo se activan según temperatura máxima exterior")
    func climateControlActivatesFromOutdoorTemperature() throws {
        let both = try Room(
            name: "Salón",
            placement: .indoor,
            skyObstruction: .streetOrBuildings,
            hasAirConditioning: true,
            hasHeating: true,
            heatingTemperatureCelsius: 21,
            coolingTemperatureCelsius: 24
        )
        let plain = try Room(name: "Salón", placement: .indoor, skyObstruction: .streetOrBuildings)

        #expect(WateringEngine.activeClimateMode(for: both, weather: mildWeather) == .none)
        #expect(WateringEngine.activeClimateMode(for: both, weather: coldWeather) == .heating(targetCelsius: 21))
        #expect(WateringEngine.activeClimateMode(for: both, weather: hotWeather) == .cooling(targetCelsius: 24))

        // Tiempo templado: no acorta
        let mildPlain = WateringEngine.calculate(profile: .monstera, room: plain, season: .spring, weather: mildWeather)
        let mildBoth = WateringEngine.calculate(profile: .monstera, room: both, season: .spring, weather: mildWeather)
        #expect(mildBoth.intervalDays == mildPlain.intervalDays)

        // Invierno frío: calefacción activa acorta
        let coldPlain = WateringEngine.calculate(profile: .monstera, room: plain, season: .winter, weather: coldWeather)
        let coldHeated = WateringEngine.calculate(profile: .monstera, room: both, season: .winter, weather: coldWeather)
        #expect(coldHeated.intervalDays < coldPlain.intervalDays)

        // Verano caluroso: aire activo acorta
        let hotPlain = WateringEngine.calculate(profile: .monstera, room: plain, season: .summer, weather: hotWeather)
        let hotCooled = WateringEngine.calculate(profile: .monstera, room: both, season: .summer, weather: hotWeather)
        #expect(hotCooled.intervalDays < hotPlain.intervalDays)
    }

    @Test("Temperatura objetivo y proximidad directa acortan más el intervalo")
    func targetTemperatureAndDirectExposureShortenFurther() throws {
        let coolRoom = try Room(name: "Salón", placement: .indoor, hasHeating: true, heatingTemperatureCelsius: 20)
        let warmRoom = try Room(name: "Salón", placement: .indoor, hasHeating: true, heatingTemperatureCelsius: 24)
        let species = try Species(scientificName: "Monstera deliciosa")
        let away = try Plant(species: species, roomID: coolRoom.id, climateExposure: .away)
        let near = try Plant(species: species, roomID: warmRoom.id, climateExposure: .nearHeating)

        let awayRec = WateringEngine.calculate(profile: .monstera, room: coolRoom, plant: away, season: .winter, weather: coldWeather)
        let nearRec = WateringEngine.calculate(profile: .monstera, room: warmRoom, plant: near, season: .winter, weather: coldWeather)

        #expect(nearRec.intervalDays < awayRec.intervalDays)
    }

    @Test("Humedad exterior del tiempo ajusta el intervalo de riego")
    func outdoorRelativeHumidityAdjustsInterval() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let dryWeather = DailyWeatherSummary(
            temperatureCelsius: 24,
            minTemperatureCelsius: 16,
            maxTemperatureCelsius: 26,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 3.5,
            relativeHumidityPercent: 25
        )
        let humidWeather = DailyWeatherSummary(
            temperatureCelsius: 24,
            minTemperatureCelsius: 16,
            maxTemperatureCelsius: 26,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 3.5,
            relativeHumidityPercent: 90
        )

        let dryRec = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .spring, weather: dryWeather)
        let humidRec = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .spring, weather: humidWeather)
        #expect(dryRec.intervalDays < humidRec.intervalDays)
    }

    @Test("ET₀ alta aumenta el riego y ET₀ baja lo reduce en exterior")
    func evapotranspirationAdjustsOutdoorWatering() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let highET = DailyWeatherSummary(temperatureCelsius: 34, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 6.5)
        let lowET = DailyWeatherSummary(temperatureCelsius: 8, expectedRainMillimetersTomorrow: 0, evapotranspirationMillimeters: 1.0)

        let summerPlan = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .summer, weather: highET)
        let winterPlan = WateringEngine.calculate(profile: .rosemary, room: terraza, season: .winter, weather: lowET)

        #expect(summerPlan.intervalDays < winterPlan.intervalDays)
        #expect(summerPlan.amountMilliliters > winterPlan.amountMilliliters)
    }

    @Test("Posponer por lluvia solo en exterior al descubierto con lluvia suficiente")
    func rainPostponesOnlyExposedOutdoorWithSufficientRain() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .streetOrBuildings)
        let rosemary = try Species(scientificName: "Salvia rosmarinus", commonName: "Romero")
        let exposedPlant = try Plant(species: rosemary, roomID: terraza.id, lightExposure: .outdoorFullSky)
        let coveredPlant = try Plant(species: rosemary, roomID: terraza.id, lightExposure: .outdoorCovered)

        let heavyRain = DailyWeatherSummary(temperatureCelsius: 14, expectedRainMillimetersTomorrow: 8.0, evapotranspirationMillimeters: 2.0)
        let drizzle = DailyWeatherSummary(temperatureCelsius: 14, expectedRainMillimetersTomorrow: 1.0, evapotranspirationMillimeters: 2.0)

        let outdoorRain = WateringEngine.calculate(profile: .rosemary, room: terraza, plant: exposedPlant, season: .autumn, weather: heavyRain)
        #expect(outdoorRain.postponedForRain == true)
        #expect(outdoorRain.postponeReason == "Previsión de lluvia")
        #expect(outdoorRain.postponeDays >= 2)

        let coveredRain = WateringEngine.calculate(profile: .rosemary, room: terraza, plant: coveredPlant, season: .autumn, weather: heavyRain)
        #expect(coveredRain.postponedForRain == false)

        let outdoorDrizzle = WateringEngine.calculate(profile: .rosemary, room: terraza, plant: exposedPlant, season: .autumn, weather: drizzle)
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

    @Test("Plan de hoy separa pendientes, pospuestas por lluvia y calcula la próxima fecha futura (@REQ-102)")
    func planForTodayGroupsDuePostponedAndUpcoming() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 20))!
        let inThreeDays = calendar.date(byAdding: .day, value: 3, to: today)!

        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .openSky)
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)

        let moni = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Moni",
            roomID: salon.id
        )
        let romero = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            roomID: terraza.id,
            lightExposure: .outdoorFullSky
        )
        let romeroCubierto = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            nickname: "Romero techo",
            roomID: terraza.id,
            lightExposure: .outdoorCovered
        )
        let futureCactus = try Plant(
            species: try Species(scientificName: "Opuntia ficus-indica", commonName: "Cactus"),
            roomID: salon.id,
            lastWateredAt: today,
            nextWateringDate: inThreeDays
        )

        let rainyWeather = DailyWeatherSummary(
            temperatureCelsius: 12,
            expectedRainMillimetersTomorrow: 8.0,
            evapotranspirationMillimeters: 2.0
        )

        let plan = WateringEngine.planForToday(
            plants: [moni, romero, romeroCubierto, futureCactus],
            rooms: [salon, terraza],
            weather: rainyWeather,
            now: today,
            latitude: 40.42,
            calendar: calendar
        )

        #expect(plan.dueToday.map(\.plantDisplayName) == ["Moni", "Romero techo"])
        #expect(plan.postponedByRain.map(\.plantDisplayName) == ["Romero"])
        #expect(plan.postponedByRain.first?.postponeReason == "Previsión de lluvia")
        #expect(plan.nextUpcomingDate == inThreeDays)
    }

    @Test("Calendario de riego proyecta próximos riegos y desplaza por lluvia solo exterior al descubierto (@REQ-102)")
    func upcomingScheduleProjectsEventsAndRespectsRainAndCovered() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 21))!

        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .streetOrBuildings)
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)

        let moni = try Plant(
            species: try Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán"),
            nickname: "Moni",
            roomID: salon.id,
            nextWateringDate: today,
            customWateringIntervalDays: 7
        )
        let romeroExposed = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            nickname: "Romero sol",
            roomID: terraza.id,
            customWateringIntervalDays: 10,
            lightExposure: .outdoorFullSky
        )
        let romeroCovered = try Plant(
            species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"),
            nickname: "Romero techo",
            roomID: terraza.id,
            customWateringIntervalDays: 10,
            lightExposure: .outdoorCovered
        )

        let rainyWeather = DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 8.0,
            evapotranspirationMillimeters: 2.0
        )

        let schedule = WateringEngine.upcomingSchedule(
            plants: [moni, romeroExposed, romeroCovered],
            rooms: [salon, terraza],
            weather: rainyWeather,
            from: today,
            days: 30,
            latitude: 40.42,
            calendar: calendar
        )

        let todayEvents = schedule[today] ?? []
        #expect(todayEvents.map(\.plantDisplayName) == ["Moni", "Romero techo"])

        let inTwoDays = calendar.date(byAdding: .day, value: 2, to: today)!
        let postponedFirst = schedule[inTwoDays] ?? []
        #expect(postponedFirst.map(\.plantDisplayName) == ["Romero sol"])

        let inSevenDays = calendar.date(byAdding: .day, value: 7, to: today)!
        #expect((schedule[inSevenDays] ?? []).contains { $0.plantDisplayName == "Moni" })
    }

    @Test("Tamaño de planta/maceta y plato de agua ajustan mililitros e intervalo")
    func plantSizeAndSaucerAdjustWatering() throws {
        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .streetOrBuildings)
        let species = try Species(scientificName: "Monstera deliciosa")
        let small = try Plant(species: species, roomID: salon.id, size: .small)
        let medium = try Plant(species: species, roomID: salon.id, size: .medium)
        let large = try Plant(species: species, roomID: salon.id, size: .large)
        let withSaucer = try Plant(species: species, roomID: salon.id, size: .large, hasDrainageSaucer: true)

        let smallRec = WateringEngine.calculate(profile: .monstera, room: salon, plant: small, season: .spring, weather: mildWeather)
        let mediumRec = WateringEngine.calculate(profile: .monstera, room: salon, plant: medium, season: .spring, weather: mildWeather)
        let largeRec = WateringEngine.calculate(profile: .monstera, room: salon, plant: large, season: .spring, weather: mildWeather)
        let saucerRec = WateringEngine.calculate(profile: .monstera, room: salon, plant: withSaucer, season: .spring, weather: mildWeather)

        #expect(smallRec.amountMilliliters < mediumRec.amountMilliliters)
        #expect(mediumRec.amountMilliliters < largeRec.amountMilliliters)
        #expect(largeRec.intervalDays >= smallRec.intervalDays)
        #expect(saucerRec.intervalDays >= largeRec.intervalDays)
    }

    @Test("Bomba frío/calor actúa como calefacción en frío y aire en calor")
    func heatPumpActivatesForBothColdAndHot() throws {
        let pumpRoom = try Room(name: "Salón", placement: .indoor, hasHeatPump: true)
        let plainRoom = try Room(name: "Salón", placement: .indoor)
        let species = try Species(scientificName: "Monstera deliciosa")
        let underPump = try Plant(species: species, roomID: pumpRoom.id, climateExposure: .underHeatPump)

        #expect(WateringEngine.activeClimateMode(for: pumpRoom, weather: mildWeather) == .none)
        #expect(WateringEngine.activeClimateMode(for: pumpRoom, weather: coldWeather) == .heating(targetCelsius: 21))
        #expect(WateringEngine.activeClimateMode(for: pumpRoom, weather: hotWeather) == .cooling(targetCelsius: 24))

        let plainCold = WateringEngine.calculate(profile: .monstera, room: plainRoom, season: .winter, weather: coldWeather)
        let pumpCold = WateringEngine.calculate(profile: .monstera, room: pumpRoom, plant: underPump, season: .winter, weather: coldWeather)
        #expect(pumpCold.intervalDays < plainCold.intervalDays)

        let plainHot = WateringEngine.calculate(profile: .monstera, room: plainRoom, season: .summer, weather: hotWeather)
        let pumpHot = WateringEngine.calculate(profile: .monstera, room: pumpRoom, plant: underPump, season: .summer, weather: hotWeather)
        #expect(pumpHot.intervalDays < plainHot.intervalDays)
    }

    @Test("Exposición combinada a calefacción y aire se alterna y acelera el riego en frío y calor")
    func combinedHeatingAndACExposure() throws {
        var exposure: ClimateExposure = .away
        exposure = exposure.toggling(.nearHeating)
        #expect(exposure == .nearHeating)
        exposure = exposure.toggling(.underAC)
        #expect(exposure == .nearHeatingAndAC)
        #expect(exposure.isSelectedOption(.nearHeating))
        #expect(exposure.isSelectedOption(.underAC))
        #expect(exposure.isExposedToHeating)
        #expect(exposure.isExposedToCooling)
        #expect(exposure.toggling(.nearHeating) == .underAC)
        #expect(exposure.toggling(.away) == .away)

        let bothRoom = try Room(name: "Salón", placement: .indoor, hasAirConditioning: true, hasHeating: true)
        let plainRoom = try Room(name: "Salón", placement: .indoor)
        let plant = try Plant(
            species: try Species(scientificName: "Monstera deliciosa"),
            roomID: bothRoom.id,
            climateExposure: .nearHeatingAndAC
        )

        let plainCold = WateringEngine.calculate(profile: .monstera, room: plainRoom, season: .winter, weather: coldWeather)
        let bothCold = WateringEngine.calculate(profile: .monstera, room: bothRoom, plant: plant, season: .winter, weather: coldWeather)
        #expect(bothCold.intervalDays < plainCold.intervalDays)

        let plainHot = WateringEngine.calculate(profile: .monstera, room: plainRoom, season: .summer, weather: hotWeather)
        let bothHot = WateringEngine.calculate(profile: .monstera, room: bothRoom, plant: plant, season: .summer, weather: hotWeather)
        #expect(bothHot.intervalDays < plainHot.intervalDays)
    }

    @Test("Comprobación de sustrato pospone 0, 2 o 3 días")
    func substrateMoisturePostponesCorrectly() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 21))!

        #expect(WateringEngine.postponedDate(for: .dry, from: today, calendar: calendar) == today)
        #expect(WateringEngine.postponedDate(for: .slightlyMoist, from: today, calendar: calendar) == calendar.date(byAdding: .day, value: 2, to: today)!)
        #expect(WateringEngine.postponedDate(for: .wet, from: today, calendar: calendar) == calendar.date(byAdding: .day, value: 3, to: today)!)
    }

    @Test("Nivel de hidratación refleja recién regada, días intermedios y sedienta hoy")
    func hydrationLevelCalculation() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 12))!
        let roomID = UUID()
        let species = try Species(scientificName: "Monstera deliciosa")

        let duePlant = try Plant(species: species, roomID: roomID, nextWateringDate: today)
        #expect(WateringEngine.hydrationLevel(for: duePlant, intervalDays: 8, now: today, calendar: calendar) == 0.18)

        let justWatered = try Plant(
            species: species,
            roomID: roomID,
            lastWateredAt: today,
            nextWateringDate: calendar.date(byAdding: .day, value: 8, to: today)
        )
        #expect(WateringEngine.hydrationLevel(for: justWatered, intervalDays: 8, now: today, calendar: calendar) == 1.0)

        let halfway = try Plant(
            species: species,
            roomID: roomID,
            lastWateredAt: calendar.date(byAdding: .day, value: -4, to: today),
            nextWateringDate: calendar.date(byAdding: .day, value: 4, to: today)
        )
        #expect(WateringEngine.hydrationLevel(for: halfway, intervalDays: 8, now: today, calendar: calendar) == 0.5)
    }
}
