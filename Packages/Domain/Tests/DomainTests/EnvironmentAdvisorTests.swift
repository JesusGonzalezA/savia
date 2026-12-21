import Foundation
import Testing
@testable import Domain

@Suite("@REQ-140 @REQ-141 Consejos de ambiente y reubicación")
struct EnvironmentAdvisorTests {
    @Test("Ventilación en interior solo cuando calefacción o aire están activos, sin duplicar")
    func ventilationAdviceOnlyWhenClimateActiveAndDeduplicatedPerRoom() throws {
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            skyObstruction: .openSky,
            hasHeating: true,
            hasOpenableWindow: true
        )
        let pasillo = try Room(
            name: "Pasillo",
            placement: .indoor,
            skyObstruction: .courtyardOrAwning,
            hasHeating: true,
            hasOpenableWindow: false
        )
        let species = try Species(scientificName: "Monstera deliciosa", commonName: "Monstera")
        let plants = try [
            Plant(species: species, roomID: salon.id),
            Plant(species: species, roomID: salon.id),
            Plant(species: species, roomID: pasillo.id),
        ]

        let coldAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [salon, pasillo],
            plants: plants,
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 2, maxTemperatureCelsius: 10)
        )
        let ventilation = coldAdvice.filter { $0.kind == .ventilateRoom }
        #expect(ventilation.count == 1)
        #expect(ventilation.first?.roomID == salon.id)

        // En clima templado no se recomienda ventilar por climatización.
        let mildAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [salon, pasillo],
            plants: plants,
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 12, maxTemperatureCelsius: 20)
        )
        #expect(mildAdvice.filter { $0.kind == .ventilateRoom }.isEmpty)
    }

    @Test("Aviso cuando una planta está junto a calefacción activa o bajo aire activo")
    func directClimateExposureAdvice() throws {
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            hasAirConditioning: true,
            hasHeating: true
        )
        let species = try Species(scientificName: "Monstera deliciosa")
        let nearHeat = try Plant(species: species, nickname: "Moni", roomID: salon.id, climateExposure: .nearHeating)
        let underAC = try Plant(species: species, nickname: "Potus", roomID: salon.id, climateExposure: .underAC)
        let both = try Plant(species: species, nickname: "Ficus", roomID: salon.id, climateExposure: .nearHeatingAndAC)

        let coldAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [salon],
            plants: [nearHeat, underAC, both],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 1, maxTemperatureCelsius: 11)
        )
        #expect(coldAdvice.contains { $0.kind == .nearActiveHeating && $0.plantID == nearHeat.id })
        #expect(coldAdvice.contains { $0.kind == .nearActiveHeating && $0.plantID == both.id })
        #expect(!coldAdvice.contains { $0.kind == .underActiveAC })

        let hotAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [salon],
            plants: [nearHeat, underAC, both],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 22, maxTemperatureCelsius: 33)
        )
        #expect(hotAdvice.contains { $0.kind == .underActiveAC && $0.plantID == underAC.id })
        #expect(hotAdvice.contains { $0.kind == .underActiveAC && $0.plantID == both.id })
        #expect(!hotAdvice.contains { $0.kind == .nearActiveHeating })
    }

    @Test("Sugiere bajar toldo con calor fuerte y recogerlo con tiempo templado o fresco")
    func awningAdviceMatchesTemperature() throws {
        let terraza = try Room(
            name: "Terraza",
            placement: .outdoor,
            orientation: .south,
            skyObstruction: .openSky,
            hasRetractableAwning: true,
            isAwningDeployed: false
        )
        let salon = try Room(
            name: "Salón",
            placement: .indoor,
            orientation: .south,
            skyObstruction: .openSky,
            shadedByRoomID: terraza.id
        )
        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus"), roomID: terraza.id)
        let moni = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id)

        let hotAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [terraza, salon],
            plants: [romero, moni],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 20, maxTemperatureCelsius: 32)
        )
        #expect(hotAdvice.contains { $0.kind == .deployAwning && $0.roomID == terraza.id && $0.message.contains("Salón") })

        var deployedTerraza = terraza
        deployedTerraza.isAwningDeployed = true
        let coolAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: [deployedTerraza, salon],
            plants: [romero, moni],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 12, maxTemperatureCelsius: 19)
        )
        #expect(coolAdvice.contains { $0.kind == .retractAwning && $0.roomID == terraza.id })
    }

    @Test("Aviso de helada solo para plantas de exterior sensibles al frío")
    func frostWarningOnlyForOutdoorColdSensitivePlants() throws {
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .openSky)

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
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: terraza.id)

        let advice = EnvironmentAdvisor.dailyAdvice(
            rooms: [terraza],
            plants: [romero],
            needsByPlantID: [:],
            forecast: EnvironmentForecast(minTemperatureCelsius: 24, maxTemperatureCelsius: 39)
        )

        #expect(advice.contains { $0.kind == .heatwaveWarning && $0.roomID == terraza.id })
    }

    @Test("Reubicación usa luz calculada y sugiere estancia adecuada existente por nombre")
    func relocationUsesCalculatedLightAndSuggestsRoom() throws {
        let pasillo = try Room(name: "Pasillo", placement: .indoor, orientation: .north, skyObstruction: .courtyardOrAwning)
        let terraza = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let salon = try Room(name: "Salón", placement: .indoor, orientation: .east, skyObstruction: .streetOrBuildings)

        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: pasillo.id, lightExposure: .farFromWindow)
        let calathea = try Plant(species: try Species(scientificName: "Goeppertia", commonName: "Calathea"), roomID: terraza.id, lightExposure: .outdoorFullSky)
        let monstera = try Plant(species: try Species(scientificName: "Monstera deliciosa"), roomID: salon.id, lightExposure: .nearWindow)

        let needs: [UUID: SpeciesEnvironmentNeeds] = [
            romero.id: SpeciesEnvironmentNeeds(indoorOnly: false, minimumLight: .directSun, toleratesDirectSun: true, coldSensitive: false),
            calathea.id: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true),
            monstera.id: SpeciesEnvironmentNeeds(indoorOnly: true, minimumLight: .medium, toleratesDirectSun: false, coldSensitive: true),
        ]

        let advice = EnvironmentAdvisor.relocationAdvice(
            rooms: [pasillo, terraza, salon],
            plants: [romero, calathea, monstera],
            needsByPlantID: needs,
            latitude: 40.42,
            month: 7
        )

        let romeroTip = advice.first { $0.plantID == romero.id }
        #expect(romeroTip?.kind == .relocationTooDark)
        #expect(romeroTip?.suggestedRoomName == "Terraza")

        let calatheaTip = advice.first { $0.plantID == calathea.id }
        #expect(calatheaTip?.kind == .relocationMoveIndoors)
        #expect(calatheaTip?.suggestedRoomName == "Salón")

        #expect(advice.contains { $0.plantID == monstera.id } == false)
    }

    @Test("Necesidades por especie y aviso al mover a estancia incompatible (@REQ-047 @REQ-141)")
    func speciesNeedsAndRelocationWarning() throws {
        let pasillo = try Room(name: "Pasillo", placement: .indoor, orientation: .north, skyObstruction: .courtyardOrAwning)
        let romero = try Plant(species: try Species(scientificName: "Salvia rosmarinus", commonName: "Romero"), roomID: pasillo.id)
        let warning = EnvironmentAdvisor.relocationWarning(for: romero, movingTo: pasillo, latitude: 40.42, month: 4)
        #expect(warning?.kind == .relocationTooDark)

        let albahacaNeeds = SpeciesEnvironmentNeeds.forSpecies("Ocimum basilicum")
        #expect(albahacaNeeds.coldSensitive == true)
        #expect(albahacaNeeds.minimumLight == .directSun)

        let monsteraNeeds = SpeciesEnvironmentNeeds.forSpecies("Monstera deliciosa")
        #expect(monsteraNeeds.indoorOnly == true)
    }

    @Test("GardenBackupExporter genera JSON legible sin blobs binarios de fotos (#29 #30)")
    func backupExporterProducesReadableJSONWithoutPhotoBlobs() throws {
        let madrid = try ApproximateLocation(exactLatitude: 40.41678, exactLongitude: -3.70379, zoneLabel: "Madrid")
        let house = try House(name: "Mi piso", location: madrid)
        let salon = try Room(name: "Salón", placement: .indoor, skyObstruction: .openSky)
        let plant = try Plant(
            species: try Species(scientificName: "Monstera deliciosa"),
            nickname: "Moni",
            roomID: salon.id,
            photoData: Data("FAKE_BINARY_PHOTO_PAYLOAD".utf8)
        )

        let jsonData = try GardenBackupExporter.encodeJSON(
            house: house,
            rooms: [salon],
            plants: [plant],
            diagnoses: []
        )
        let jsonString = String(decoding: jsonData, as: UTF8.self)
        #expect(jsonString.contains("\"schemaVersion\" : 1"))
        #expect(jsonString.contains("40.42"))
        #expect(!jsonString.contains("40.41678"))
        #expect(!jsonString.contains("FAKE_BINARY_PHOTO_PAYLOAD"))
    }
}
