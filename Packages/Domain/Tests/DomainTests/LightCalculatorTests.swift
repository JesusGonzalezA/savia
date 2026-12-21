import Foundation
import Testing
@testable import Domain

@Suite("@REQ-020 @REQ-141 Cálculo dinámico de luz")
struct LightCalculatorTests {
    @Test("Estación depende del mes y del hemisferio")
    func seasonRespectsHemisphere() {
        #expect(LightCalculator.season(forMonth: 7, latitude: 40.42) == .summer)
        #expect(LightCalculator.season(forMonth: 1, latitude: 40.42) == .winter)
        #expect(LightCalculator.season(forMonth: 4, latitude: 40.42) == .spring)
        #expect(LightCalculator.season(forMonth: 10, latitude: 40.42) == .autumn)

        // Hemisferio sur (ej. Buenos Aires -34.6)
        #expect(LightCalculator.season(forMonth: 1, latitude: -34.6) == .summer)
        #expect(LightCalculator.season(forMonth: 7, latitude: -34.6) == .winter)
        #expect(LightCalculator.season(forMonth: 4, latitude: -34.6) == .autumn)
        #expect(LightCalculator.season(forMonth: 10, latitude: -34.6) == .spring)
    }

    @Test("Orientación sur despejada en verano tiene más luz que norte en invierno (hemisferio norte)")
    func orientationAndSeasonAffectLightInNorthernHemisphere() throws {
        let southOpen = try Room(name: "Salón sur", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let northOpen = try Room(name: "Salón norte", placement: .indoor, orientation: .north, skyObstruction: .openSky)

        let summerSouth = LightCalculator.effectiveLightLevel(
            latitude: 40.42,
            month: 7,
            room: southOpen,
            plantExposure: .windowSill
        )
        let winterNorth = LightCalculator.effectiveLightLevel(
            latitude: 40.42,
            month: 1,
            room: northOpen,
            plantExposure: .windowSill
        )

        #expect(summerSouth == .directSun)
        #expect(winterNorth == .low || winterNorth == .medium)
        #expect(summerSouth != winterNorth)
    }

    @Test("Hemisferio sur invierte la orientación favorable (norte > sur)")
    func southernHemispherePrefersNorth() throws {
        let north = try Room(name: "Norte", placement: .indoor, orientation: .north, skyObstruction: .openSky)
        let south = try Room(name: "Sur", placement: .indoor, orientation: .south, skyObstruction: .openSky)

        let northWinter = LightCalculator.effectiveLightLevel(
            latitude: -34.6,
            month: 7,
            room: north,
            plantExposure: .windowSill
        )
        let southWinter = LightCalculator.effectiveLightLevel(
            latitude: -34.6,
            month: 7,
            room: south,
            plantExposure: .windowSill
        )
        #expect(rank(northWinter) > rank(southWinter))
    }

    @Test("Despeje del cielo reduce la luz de despejada a patio interior o toldo")
    func skyObstructionReducesLight() throws {
        let open = try Room(name: "Despejada", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let courtyard = try Room(name: "Patio", placement: .indoor, orientation: .south, skyObstruction: .courtyardOrAwning)

        let openLight = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 4, room: open, plantExposure: .nearWindow)
        let courtyardLight = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 4, room: courtyard, plantExposure: .nearWindow)

        #expect(rank(openLight) > rank(courtyardLight))
    }

    @Test("Topes físicos impiden sol directo bajo techo, en sombra fija, al fondo o en ventana al polo")
    func physicalCapsApplyBeforeCalibration() throws {
        let southOutdoor = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let southIndoor = try Room(name: "Salón", placement: .indoor, orientation: .south, skyObstruction: .openSky)
        let northIndoor = try Room(name: "Norte", placement: .indoor, orientation: .north, skyObstruction: .openSky)

        let covered = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: southOutdoor, plantExposure: .outdoorCovered)
        let shade = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: southOutdoor, plantExposure: .outdoorShade)
        let farIndoor = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: southIndoor, plantExposure: .farFromWindow)
        let nearIndoor = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: southIndoor, plantExposure: .nearWindow)
        let northSill = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: northIndoor, plantExposure: .windowSill)

        #expect(rank(covered) <= rank(.bright))
        #expect(rank(shade) <= rank(.medium))
        #expect(rank(farIndoor) <= rank(.medium))
        #expect(rank(nearIndoor) <= rank(.bright))
        #expect(rank(northSill) <= rank(.bright))
    }

    @Test("Calibración de luz desplaza un nivel y hace clamp entre poca luz y sol directo")
    func calibrationShiftsOneStepWithClamp() throws {
        let room = try Room(name: "Salón", placement: .indoor, orientation: .east, skyObstruction: .streetOrBuildings)
        let auto = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 4, room: room, plantExposure: .nearWindow, calibration: .auto)
        let darker = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 4, room: room, plantExposure: .nearWindow, calibration: .darker)
        let brighter = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 4, room: room, plantExposure: .nearWindow, calibration: .brighter)

        #expect(rank(darker) == max(0, rank(auto) - 1))
        #expect(rank(brighter) == min(3, rank(auto) + 1))

        let darkRoom = try Room(name: "Pasillo", placement: .indoor, orientation: .north, skyObstruction: .courtyardOrAwning)
        #expect(LightCalculator.effectiveLightLevel(latitude: 40.42, month: 1, room: darkRoom, plantExposure: .farFromWindow, calibration: .darker) == .low)

        let sunnyRoom = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        #expect(LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: sunnyRoom, plantExposure: .outdoorFullSky, calibration: .brighter) == .directSun)
    }

    @Test("Toldo bajado reduce la luz propia y la de la estancia interior vinculada")
    func deployedAwningShadesRoomAndLinkedIndoorRoom() throws {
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
            shadedByRoomID: terraza.id
        )
        let terrazaSinToldo = try Room(name: "Terraza", placement: .outdoor, orientation: .south, skyObstruction: .openSky)
        let salonSinToldo = try Room(name: "Salón", placement: .indoor, orientation: .south, skyObstruction: .openSky)

        #expect(LightCalculator.isShadedByDeployedAwning(room: terraza, allRooms: [terraza, salon]) == true)
        #expect(LightCalculator.isShadedByDeployedAwning(room: salon, allRooms: [terraza, salon]) == true)

        let terrazaShaded = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: terraza, plantExposure: .outdoorFullSky, awningDeployed: true)
        let terrazaUnshaded = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: terrazaSinToldo, plantExposure: .outdoorFullSky, awningDeployed: false)
        #expect(rank(terrazaShaded) < rank(terrazaUnshaded))

        let salonShaded = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: salon, plantExposure: .windowSill, awningDeployed: true)
        let salonUnshaded = LightCalculator.effectiveLightLevel(latitude: 40.42, month: 7, room: salonSinToldo, plantExposure: .windowSill, awningDeployed: false)
        #expect(rank(salonShaded) < rank(salonUnshaded))
    }

    private func rank(_ level: LightLevel) -> Int {
        switch level {
        case .low: 0
        case .medium: 1
        case .bright: 2
        case .directSun: 3
        }
    }
}
