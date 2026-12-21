import Foundation

public struct SpeciesEnvironmentNeeds: Sendable, Equatable, Codable {
    public let indoorOnly: Bool
    public let minimumLight: LightLevel
    public let toleratesDirectSun: Bool
    public let coldSensitive: Bool

    public init(
        indoorOnly: Bool,
        minimumLight: LightLevel,
        toleratesDirectSun: Bool,
        coldSensitive: Bool
    ) {
        self.indoorOnly = indoorOnly
        self.minimumLight = minimumLight
        self.toleratesDirectSun = toleratesDirectSun
        self.coldSensitive = coldSensitive
    }

    /// Necesidades ambientales base consultando primero el catálogo local (@REQ-140, @REQ-141).
    public static func forSpecies(_ scientificName: String) -> SpeciesEnvironmentNeeds {
        if let entry = LocalPlantCatalog.entry(for: scientificName) {
            return entry.environmentNeeds
        }
        let lower = scientificName.lowercased()
        if lower.contains("monstera") || lower.contains("calathea") || lower.contains("goeppertia")
            || lower.contains("epipremnum") || lower.contains("pothos") || lower.contains("ficus") {
            return SpeciesEnvironmentNeeds(
                indoorOnly: true,
                minimumLight: .medium,
                toleratesDirectSun: false,
                coldSensitive: true
            )
        }
        if lower.contains("rosmarinus") || lower.contains("salvia") || lower.contains("romero")
            || lower.contains("lavandula") || lower.contains("thymus")
            || lower.contains("cactus") || lower.contains("opuntia") {
            return SpeciesEnvironmentNeeds(
                indoorOnly: false,
                minimumLight: .directSun,
                toleratesDirectSun: true,
                coldSensitive: false
            )
        }
        if lower.contains("ocimum") || lower.contains("albahaca")
            || lower.contains("citrus") || lower.contains("limon") {
            return SpeciesEnvironmentNeeds(
                indoorOnly: false,
                minimumLight: .directSun,
                toleratesDirectSun: true,
                coldSensitive: true
            )
        }
        return SpeciesEnvironmentNeeds(
            indoorOnly: false,
            minimumLight: .medium,
            toleratesDirectSun: true,
            coldSensitive: true
        )
    }
}

public struct EnvironmentForecast: Sendable, Equatable {
    public let minTemperatureCelsius: Double
    public let maxTemperatureCelsius: Double

    public init(minTemperatureCelsius: Double, maxTemperatureCelsius: Double) {
        self.minTemperatureCelsius = minTemperatureCelsius
        self.maxTemperatureCelsius = maxTemperatureCelsius
    }
}

public enum EnvironmentAdviceKind: String, Sendable, Equatable {
    case ventilateRoom
    case nearActiveHeating
    case underActiveAC
    case deployAwning
    case retractAwning
    case frostWarning
    case heatwaveWarning
    case relocationTooDark
    case relocationDirectSunBurn
    case relocationMoveIndoors
}

public struct EnvironmentAdvice: Sendable, Equatable {
    public let kind: EnvironmentAdviceKind
    public let roomID: UUID
    public let plantID: UUID?
    public let suggestedRoomName: String?
    public let message: String

    public init(
        kind: EnvironmentAdviceKind,
        roomID: UUID,
        plantID: UUID? = nil,
        suggestedRoomName: String? = nil,
        message: String
    ) {
        self.kind = kind
        self.roomID = roomID
        self.plantID = plantID
        self.suggestedRoomName = suggestedRoomName
        self.message = message
    }
}

/// Evaluador puro de consejos de ambiente y reubicación (@REQ-140, @REQ-141).
public enum EnvironmentAdvisor {
    public static let frostThresholdCelsius: Double = 1.0
    public static let heatwaveThresholdCelsius: Double = 36.0

    public static func dailyAdvice(
        rooms: [Room],
        plants: [Plant],
        needsByPlantID: [UUID: SpeciesEnvironmentNeeds],
        forecast: EnvironmentForecast
    ) -> [EnvironmentAdvice] {
        var advice: [EnvironmentAdvice] = []
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        var ventilatedRoomIDs: Set<UUID> = []
        var heatwaveRoomIDs: Set<UUID> = []

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let needs = needsByPlantID[plant.id]
            let activeClimate = WateringEngine.activeClimateMode(
                for: room,
                maxOutdoorTemperatureCelsius: forecast.maxTemperatureCelsius
            )

            // 1. Ventilación en interior con ventana solo cuando la climatización está activa (una vez por estancia).
            if room.placement == .indoor,
               room.hasOpenableWindow,
               activeClimate != .none,
               !ventilatedRoomIDs.contains(room.id) {
                ventilatedRoomIDs.insert(room.id)
                advice.append(EnvironmentAdvice(
                    kind: .ventilateRoom,
                    roomID: room.id,
                    message: "Ventila \(room.name) unos minutos al día para renovar el aire."
                ))
            }

            // 2. Proximidad directa a calefacción, aire acondicionado o bomba frío/calor activos.
            switch activeClimate {
            case .heating:
                if plant.climateExposure == .nearHeating || plant.climateExposure == .underHeatPump {
                    advice.append(EnvironmentAdvice(
                        kind: .nearActiveHeating,
                        roomID: room.id,
                        plantID: plant.id,
                        message: "\(plant.baseDisplayName) está junto a la calefacción activa en \(room.name). Sepárala un poco para evitar que se reseque."
                    ))
                }
            case .cooling:
                if plant.climateExposure == .underAC || plant.climateExposure == .underHeatPump {
                    advice.append(EnvironmentAdvice(
                        kind: .underActiveAC,
                        roomID: room.id,
                        plantID: plant.id,
                        message: "\(plant.baseDisplayName) está bajo el aire acondicionado activo en \(room.name). Vigila el frío directo en sus hojas."
                    ))
                }
            case .none:
                break
            }

            // 3. Aviso de helada solo para exterior y especies sensibles al frío.
            if room.placement == .outdoor,
               forecast.minTemperatureCelsius <= frostThresholdCelsius,
               needs?.coldSensitive == true {
                advice.append(EnvironmentAdvice(
                    kind: .frostWarning,
                    roomID: room.id,
                    plantID: plant.id,
                    message: "Aviso de helada: protege o mete dentro a \(plant.baseDisplayName)."
                ))
            }

            // 4. Aviso de ola de calor para exterior (una vez por estancia).
            if room.placement == .outdoor,
               forecast.maxTemperatureCelsius >= heatwaveThresholdCelsius,
               !heatwaveRoomIDs.contains(room.id) {
                heatwaveRoomIDs.insert(room.id)
                advice.append(EnvironmentAdvice(
                    kind: .heatwaveWarning,
                    roomID: room.id,
                    message: "Ola de calor en \(room.name): busca sombra y vigila el sustrato."
                ))
            }
        }

        // 5. Sugerencias para bajar o recoger el toldo retráctil según temperatura exterior.
        let roomIDsWithPlants = Set(plants.map(\.roomID))
        for room in rooms where room.hasRetractableAwning {
            let linkedIndoor = rooms.filter { $0.shadedByRoomID == room.id }
            let relevant = roomIDsWithPlants.contains(room.id) || linkedIndoor.contains(where: { roomIDsWithPlants.contains($0.id) })
            guard relevant else { continue }

            let linkedNames = linkedIndoor.map(\.name).joined(separator: ", ")
            if !room.isAwningDeployed && forecast.maxTemperatureCelsius >= 29.0 {
                let extra = linkedNames.isEmpty ? "" : " Protegerá también \(linkedNames)."
                advice.append(EnvironmentAdvice(
                    kind: .deployAwning,
                    roomID: room.id,
                    message: "Hace calor (\(Int(forecast.maxTemperatureCelsius.rounded())) °C): baja el toldo de \(room.name) para evitar quemaduras.\(extra)"
                ))
            } else if room.isAwningDeployed && forecast.maxTemperatureCelsius <= 22.0 {
                let extra = linkedNames.isEmpty ? "" : " Así \(linkedNames) recuperará luz natural."
                advice.append(EnvironmentAdvice(
                    kind: .retractAwning,
                    roomID: room.id,
                    message: "Día templado (\(Int(forecast.maxTemperatureCelsius.rounded())) °C): puedes recoger el toldo de \(room.name).\(extra)"
                ))
            }
        }

        return advice
    }

    public static func relocationAdvice(
        rooms: [Room],
        plants: [Plant],
        needsByPlantID: [UUID: SpeciesEnvironmentNeeds],
        latitude: Double = 40.42,
        month: Int = 4
    ) -> [EnvironmentAdvice] {
        var advice: [EnvironmentAdvice] = []
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })

        for plant in plants {
            guard let room = roomsByID[plant.roomID],
                  let needs = needsByPlantID[plant.id] else { continue }

            let awningDeployed = LightCalculator.isShadedByDeployedAwning(room: room, allRooms: rooms)
            let effectiveLight = LightCalculator.effectiveLightLevel(
                latitude: latitude,
                month: month,
                room: room,
                plantExposure: plant.lightExposure,
                calibration: plant.lightCalibration,
                awningDeployed: awningDeployed
            )

            // 1. Planta exclusivamente de interior colocada en exterior.
            if needs.indoorOnly && room.placement == .outdoor {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms, latitude: latitude, month: month)
                advice.append(EnvironmentAdvice(
                    kind: .relocationMoveIndoors,
                    roomID: room.id,
                    plantID: plant.id,
                    suggestedRoomName: better?.name,
                    message: "\(plant.baseDisplayName) es una planta de interior."
                ))
                continue
            }

            // 2. No tolera sol directo y recibe sol directo calculado.
            if !needs.toleratesDirectSun && effectiveLight == .directSun {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms, latitude: latitude, month: month)
                advice.append(EnvironmentAdvice(
                    kind: .relocationDirectSunBurn,
                    roomID: room.id,
                    plantID: plant.id,
                    suggestedRoomName: better?.name,
                    message: "El sol directo puede quemar las hojas de \(plant.baseDisplayName)."
                ))
                continue
            }

            // 3. Recibe menos luz calculada de la que necesita.
            if lightRank(effectiveLight) < lightRank(needs.minimumLight) {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms, latitude: latitude, month: month)
                advice.append(EnvironmentAdvice(
                    kind: .relocationTooDark,
                    roomID: room.id,
                    plantID: plant.id,
                    suggestedRoomName: better?.name,
                    message: "\(plant.baseDisplayName) recibe poca luz en \(room.name)."
                ))
            }
        }

        return advice
    }

    /// Evalúa si mover una planta a una estancia concreta genera un aviso de incompatibilidad (@REQ-047).
    public static func relocationWarning(
        for plant: Plant,
        movingTo room: Room,
        latitude: Double = 40.42,
        month: Int = 4
    ) -> EnvironmentAdvice? {
        var preview = plant
        preview.roomID = room.id
        if (room.placement == .outdoor) != preview.lightExposure.isOutdoor {
            preview.lightExposure = PlantLightExposure.defaultValue(for: room.placement)
        }
        let needs = SpeciesEnvironmentNeeds.forSpecies(plant.species.scientificName)
        return relocationAdvice(
            rooms: [room],
            plants: [preview],
            needsByPlantID: [plant.id: needs],
            latitude: latitude,
            month: month
        ).first
    }

    private static func bestRoom(
        for needs: SpeciesEnvironmentNeeds,
        excluding currentRoomID: UUID,
        in rooms: [Room],
        latitude: Double,
        month: Int
    ) -> Room? {
        rooms.first { candidate in
            guard candidate.id != currentRoomID else { return false }
            if needs.indoorOnly && candidate.placement != .indoor { return false }
            let candidateLight = LightCalculator.roomBaselineLight(room: candidate, allRooms: rooms, latitude: latitude, month: month)
            if !needs.toleratesDirectSun && candidateLight == .directSun { return false }
            return lightRank(candidateLight) >= lightRank(needs.minimumLight)
        }
    }

    private static func lightRank(_ level: LightLevel) -> Int {
        switch level {
        case .low: 0
        case .medium: 1
        case .bright: 2
        case .directSun: 3
        }
    }
}
