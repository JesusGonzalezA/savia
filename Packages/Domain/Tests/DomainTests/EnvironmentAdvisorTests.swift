import Foundation
import Testing
@testable import Domain

@Suite("@REQ-140 @REQ-141 Consejos de ambiente y reubicación")
struct EnvironmentAdvisorTests {
    @Test("Ventilación en interior con ventana y calefacción, sin duplicar por múltiples plantas")
    func ventilationAdviceOnlyWithWindowAndDeduplicatedPerRoom() throws {
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            lightLevel: .bright,
            hasHeating: true,
            hasOpenableWindow: true
        )
        let pasillo = try Room(
            name: "Pasillo",
            placement: .indoor,
            lightLevel: .low,
            hasHeating: true,
            hasOpenableWindow: false
        )
        let species = try Species(scientificName: "Monstera deliciosa", commonName: "Monstera")
        let plants = try [
            Plant(species: species, roomID: salon.id),
            Plant(species: species, roomID: salon.id),
            Plant(species: species, roomID: pasillo.id),
        ]

        let advice = EnvironmentAdvisor.dailyAdvice(
            rooms: [salon, pasillo],
            plants: plants,
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 10, maxTemperatureCelsius: 20)
        )

        let ventilation = advice.filter { $0.kind == .ventilateRoom }
        #expect(ventilation.count == 1)
        #expect(ventilation.first?.roomID == salon.id)
    }

    @Test("Aviso de helada solo para plantas de exterior sensibles al frío")
    func frostWarningOnlyForOutdoorColdSensitivePlants() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .bright)

        let albahaca = try Plant(species: try Species(scientificName: "Ocimum basilicum", commonName: "Albahaca"), roomID: terraza.id)
        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: terraza.id)
        let moni = try Plant(species: try Species(scientificName: "Monstera deliciosa"), nickname: "Moni", roomID: salon.id)

        let needs: [UUID: SpeciesEnvironmentNeeds] = [
            albahaca.id: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: true),
            romero.id: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false),
            moni.id: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true),
        ]

        let advice = EnvironmentAdvisor.dailyAdvice(
            rooms: [terraza, salon],
            plants: [albahaca, romero, moni],
            needsByPlantID: needs,
            forecast: EnvironmentForecast(minTemperatureCelsius: -1, maxTemperatureCelsius: 8)
        )

        let frost = advice.filter { $0.kind == .frostWarning }
        #expect(frost.count == 1)
        #expect(frost.first?.plantID == albahaca.id)
    }

    @Test("Aviso de ola de calor para plantas de exterior")
    func heatwaveWarningForOutdoorRooms() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: terraza.id)

        let advice = EnvironmentAdvisor.dailyAdvice(
            rooms: [terraza],
            plants: [romero],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 24, maxTemperatureCelsius: 39)
        )

        #expect(advice.contains { $0.kind == .heatwaveWarning && $0.roomID == terraza.id })
    }

    @Test("Reubicación sugiere mover planta a estancia adecuada existente por nombre")
    func relocationSuggestsMatchingRoomAndDetectsMismatches() throws {
        let pasillo = try Room(name: "Pasillo", placement: .indoor, lightLevel: .low)
        let terraza = try Room(name: "Terraza", placement: .outdoor, lightLevel: .directSun)
        let salon = try Room(name: "Salón", placement: .indoor, lightLevel: .medium)

        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: pasillo.id)
        let calathea = try Plant(species: try Species(scientificName: "Goeppertia", commonName: "Calathea"), roomID: terraza.id)
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id)

        let needs: [UUID: SpeciesEnvironmentNeeds] = [
            romero.id: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false),
            calathea.id: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true),
            monstera.id: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true),
        ]

        let advice = EnvironmentAdvisor.relocationAdvice(
            rooms: [pasillo, terraza, salon],
            plants: [romero, calathea, monstera],
            needsByPlantID: needs
        )

        let romeroTip = advice.first { $0.plantID == romero.id }
        #expect(romeroTip?.kind == .relocationTooDark)
        #expect(romeroTip?.suggestedRoomName == "Terraza")

        let calatheaTip = advice.first { $0.plantID == calathea.id }
        #expect(calatheaTip?.kind == .relocationMoveIndoors)
        #expect(calatheaTip?.suggestedRoomName == "Salón")

        #expect(advice.contains { $0.plantID == monstera.id } == false)
    }
}
