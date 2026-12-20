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

    /// Necesidades ambientales base estimadas por especie (@REQ-140, @REQ-141).
    public static func forSpecies(_ scientificName: String) -> SpeciesEnvironmentNeeds {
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

            // 1. Ventilación en interior con ventana y calefacción/aire (una sola vez por estancia).
            if room.placement == .indoor,
               room.hasOpenableWindow,
               (room.hasHeating || room.hasAirConditioning),
               !ventilatedRoomIDs.contains(room.id) {
                ventilatedRoomIDs.insert(room.id)
                advice.append(EnvironmentAdvice(
                    kind: .ventilateRoom,
                    roomID: room.id,
                    message: "Ventila \(room.name) unos minutos al día para renovar el aire."
                ))
            }

            // 2. Aviso de helada solo para exterior y especies sensibles al frío.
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

            // 3. Aviso de ola de calor para exterior (una vez por estancia).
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

        return advice
    }

    public static func relocationAdvice(
        rooms: [Room],
        plants: [Plant],
        needsByPlantID: [UUID: SpeciesEnvironmentNeeds]
    ) -> [EnvironmentAdvice] {
        var advice: [EnvironmentAdvice] = []
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })

        for plant in plants {
            guard let room = roomsByID[plant.roomID],
                  let needs = needsByPlantID[plant.id] else { continue }

            // 1. Planta exclusivamente de interior colocada en exterior.
            if needs.indoorOnly && room.placement == .outdoor {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms)
                advice.append(EnvironmentAdvice(
                    kind: .relocationMoveIndoors,
                    roomID: room.id,
                    plantID: plant.id,
                    suggestedRoomName: better?.name,
                    message: "\(plant.baseDisplayName) es una planta de interior."
                ))
                continue
            }

            // 2. No tolera sol directo y está en sol directo.
            if !needs.toleratesDirectSun && room.lightLevel == .directSun {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms)
                advice.append(EnvironmentAdvice(
                    kind: .relocationDirectSunBurn,
                    roomID: room.id,
                    plantID: plant.id,
                    suggestedRoomName: better?.name,
                    message: "El sol directo puede quemar las hojas de \(plant.baseDisplayName)."
                ))
                continue
            }

            // 3. Recibe menos luz de la que necesita.
            if lightRank(room.lightLevel) < lightRank(needs.minimumLight) {
                let better = bestRoom(for: needs, excluding: room.id, in: rooms)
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
    public static func relocationWarning(for plant: Plant, movingTo room: Room) -> EnvironmentAdvice? {
        var preview = plant
        preview.roomID = room.id
        let needs = SpeciesEnvironmentNeeds.forSpecies(plant.species.scientificName)
        return relocationAdvice(rooms: [room], plants: [preview], needsByPlantID: [plant.id: needs]).first
    }

    private static func bestRoom(
        for needs: SpeciesEnvironmentNeeds,
        excluding currentRoomID: UUID,
        in rooms: [Room]
    ) -> Room? {
        rooms.first { candidate in
            guard candidate.id != currentRoomID else { return false }
            if needs.indoorOnly && candidate.placement != .indoor { return false }
            if !needs.toleratesDirectSun && candidate.lightLevel == .directSun { return false }
            return lightRank(candidate.lightLevel) >= lightRank(needs.minimumLight)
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
