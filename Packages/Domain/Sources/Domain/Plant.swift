import Foundation

public struct Species: Sendable, Equatable, Hashable, Codable {
    public let scientificName: String
    public let commonName: String?

    public init(scientificName: String, commonName: String? = nil) throws {
        let cleanedScientific = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedScientific.isEmpty else {
            throw PlantValidationError.emptySpecies
        }
        let cleanedCommon = commonName?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.scientificName = cleanedScientific
        self.commonName = (cleanedCommon?.isEmpty == false) ? cleanedCommon : nil
    }
}

public enum PlantLightExposure: String, Sendable, Equatable, Codable, CaseIterable {
    // Interior
    case windowSill
    case nearWindow
    case farFromWindow
    // Exterior
    case outdoorFullSky
    case outdoorCovered
    case outdoorShade

    public var displayName: String {
        switch self {
        case .windowSill: "Pegada a la ventana"
        case .nearWindow: "Cerca de la ventana (1–2 m)"
        case .farFromWindow: "Al fondo (>3 m)"
        case .outdoorFullSky: "Al descubierto"
        case .outdoorCovered: "Bajo techo o pérgola"
        case .outdoorShade: "Sombra fija"
        }
    }

    public var shortName: String {
        switch self {
        case .windowSill: "Ventana"
        case .nearWindow: "Cerca (1–2 m)"
        case .farFromWindow: "Al fondo"
        case .outdoorFullSky: "Al descubierto"
        case .outdoorCovered: "Bajo techo"
        case .outdoorShade: "Sombra fija"
        }
    }

    public var isOutdoor: Bool {
        switch self {
        case .outdoorFullSky, .outdoorCovered, .outdoorShade: true
        case .windowSill, .nearWindow, .farFromWindow: false
        }
    }

    public var receivesRain: Bool {
        switch self {
        case .outdoorFullSky, .outdoorShade: true
        case .outdoorCovered, .windowSill, .nearWindow, .farFromWindow: false
        }
    }

    public static func options(for placement: RoomPlacement) -> [PlantLightExposure] {
        switch placement {
        case .indoor: [.windowSill, .nearWindow, .farFromWindow]
        case .outdoor: [.outdoorFullSky, .outdoorCovered, .outdoorShade]
        }
    }

    public static func defaultValue(for placement: RoomPlacement) -> PlantLightExposure {
        switch placement {
        case .indoor: .nearWindow
        case .outdoor: .outdoorFullSky
        }
    }
}

public enum LightCalibration: Int, Sendable, Equatable, Codable, CaseIterable {
    case darker = -1
    case auto = 0
    case brighter = 1

    public var displayName: String {
        switch self {
        case .darker: "Más oscura"
        case .auto: "Automática"
        case .brighter: "Más luminosa"
        }
    }
}

public enum ClimateExposure: String, Sendable, Equatable, Codable, CaseIterable {
    case away
    case nearHeating
    case underAC

    public var displayName: String {
        switch self {
        case .away: "Alejada"
        case .nearHeating: "Junto a calefacción"
        case .underAC: "Bajo el aire acondicionado"
        }
    }

    public static func availableOptions(for room: Room) -> [ClimateExposure] {
        var options: [ClimateExposure] = [.away]
        guard room.placement == .indoor else { return options }
        if room.hasHeating { options.append(.nearHeating) }
        if room.hasAirConditioning { options.append(.underAC) }
        return options
    }
}

public enum PlantValidationError: Error, Sendable, Equatable {
    case emptySpecies
    case nicknameTooLong(max: Int)
    case roomRequired
    case roomNotFound
    case plantNotFound
    case cannotMoveToSameRoom
}

public struct Plant: Identifiable, Sendable, Equatable, Codable {
    public static let maxNicknameLength = 30

    public let id: UUID
    public var species: Species
    public var nickname: String?
    public var roomID: UUID
    public var photoData: Data?
    public var lastWateredAt: Date?
    public var nextWateringDate: Date?
    public var customWateringIntervalDays: Int?
    public var lightExposure: PlantLightExposure
    public var lightCalibration: LightCalibration
    public var climateExposure: ClimateExposure

    public init(
        id: UUID = UUID(),
        species: Species,
        nickname: String? = nil,
        roomID: UUID,
        photoData: Data? = nil,
        lastWateredAt: Date? = nil,
        nextWateringDate: Date? = nil,
        customWateringIntervalDays: Int? = nil,
        lightExposure: PlantLightExposure = .nearWindow,
        lightCalibration: LightCalibration = .auto,
        climateExposure: ClimateExposure = .away
    ) throws {
        let cleanedNickname = nickname?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let cleanedNickname, !cleanedNickname.isEmpty {
            guard cleanedNickname.count <= Self.maxNicknameLength else {
                throw PlantValidationError.nicknameTooLong(max: Self.maxNicknameLength)
            }
            self.nickname = cleanedNickname
        } else {
            self.nickname = nil
        }
        self.id = id
        self.species = species
        self.roomID = roomID
        self.photoData = photoData
        self.lastWateredAt = lastWateredAt
        self.nextWateringDate = nextWateringDate
        self.customWateringIntervalDays = customWateringIntervalDays
        self.lightExposure = lightExposure
        self.lightCalibration = lightCalibration
        self.climateExposure = climateExposure
    }

    public var baseDisplayName: String {
        if let nickname { return nickname }
        if let commonName = species.commonName { return commonName }
        return species.scientificName
    }
}

public enum PlantCatalog {
    /// Desambigua plantas con el mismo nombre visible dentro de la misma estancia
    /// ("Potus", "Potus 2", "Potus 3"...), respetando el orden de la lista.
    public static func displayNames(for plants: [Plant]) -> [UUID: String] {
        var countsByRoomAndName: [String: Int] = [:]
        var result: [UUID: String] = [:]

        for plant in plants {
            let base = plant.baseDisplayName
            let normalized = base.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            let key = "\(plant.roomID.uuidString)|\(normalized)"
            let count = (countsByRoomAndName[key] ?? 0) + 1
            countsByRoomAndName[key] = count
            result[plant.id] = count == 1 ? base : "\(base) \(count)"
        }
        return result
    }

    /// Busca plantas por apodo, nombre común o nombre científico sin distinguir mayúsculas ni tildes.
    public static func search(_ plants: [Plant], query: String) -> [Plant] {
        let cleaned = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        guard !cleaned.isEmpty else { return plants }

        return plants.filter { plant in
            let fields = [plant.nickname, plant.species.commonName, plant.species.scientificName]
            return fields.compactMap { $0 }.contains { field in
                field
                    .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                    .contains(cleaned)
            }
        }
    }
}
