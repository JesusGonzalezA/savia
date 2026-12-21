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

public enum PlantSize: String, Sendable, Equatable, Codable, CaseIterable {
    case small
    case medium
    case large

    public var displayName: String {
        switch self {
        case .small: "Pequeña"
        case .medium: "Mediana"
        case .large: "Grande"
        }
    }

    public var subtitle: String {
        switch self {
        case .small: "Maceta < 12 cm"
        case .medium: "Maceta 12–20 cm"
        case .large: "Maceta > 20 cm"
        }
    }

    public var waterMultiplier: Double {
        switch self {
        case .small: 0.60
        case .medium: 1.0
        case .large: 1.65
        }
    }

    public var intervalMultiplier: Double {
        switch self {
        case .small: 0.90
        case .medium: 1.0
        case .large: 1.15
        }
    }
}

public enum ClimateExposure: String, Sendable, Equatable, Codable, CaseIterable {
    case away
    case nearHeating
    case underAC
    case nearHeatingAndAC
    case underHeatPump

    public var displayName: String {
        switch self {
        case .away: "Alejada"
        case .nearHeating: "Junto a calefacción"
        case .underAC: "Bajo el aire acondicionado"
        case .nearHeatingAndAC: "Junto a calefacción y aire"
        case .underHeatPump: "Bajo bomba frío/calor"
        }
    }

    public var isExposedToHeating: Bool {
        self == .nearHeating || self == .underHeatPump || self == .nearHeatingAndAC
    }

    public var isExposedToCooling: Bool {
        self == .underAC || self == .underHeatPump || self == .nearHeatingAndAC
    }

    public func isSelectedOption(_ option: ClimateExposure) -> Bool {
        switch option {
        case .away: self == .away
        case .nearHeating: self == .nearHeating || self == .nearHeatingAndAC
        case .underAC: self == .underAC || self == .nearHeatingAndAC
        case .nearHeatingAndAC: self == .nearHeatingAndAC
        case .underHeatPump: self == .underHeatPump
        }
    }

    public func toggling(_ option: ClimateExposure) -> ClimateExposure {
        switch option {
        case .away:
            return .away
        case .underHeatPump:
            return self == .underHeatPump ? .away : .underHeatPump
        case .nearHeatingAndAC:
            return self == .nearHeatingAndAC ? .away : .nearHeatingAndAC
        case .nearHeating:
            switch self {
            case .away: return .nearHeating
            case .nearHeating: return .away
            case .underAC: return .nearHeatingAndAC
            case .nearHeatingAndAC: return .underAC
            case .underHeatPump: return .underAC
            }
        case .underAC:
            switch self {
            case .away: return .underAC
            case .underAC: return .away
            case .nearHeating: return .nearHeatingAndAC
            case .nearHeatingAndAC: return .nearHeating
            case .underHeatPump: return .nearHeating
            }
        }
    }

    public func clamped(for room: Room) -> ClimateExposure {
        guard room.placement == .indoor else { return .away }
        switch self {
        case .away:
            return .away
        case .underHeatPump:
            if room.hasHeatPump { return .underHeatPump }
            if room.hasHeating && room.hasAirConditioning { return .nearHeatingAndAC }
            if room.hasHeating { return .nearHeating }
            if room.hasAirConditioning { return .underAC }
            return .away
        case .nearHeatingAndAC:
            if room.hasHeating && room.hasAirConditioning { return .nearHeatingAndAC }
            if room.hasHeating { return .nearHeating }
            if room.hasAirConditioning { return .underAC }
            if room.hasHeatPump { return .underHeatPump }
            return .away
        case .nearHeating:
            if room.hasHeating { return .nearHeating }
            if room.hasHeatPump { return .underHeatPump }
            return .away
        case .underAC:
            if room.hasAirConditioning { return .underAC }
            if room.hasHeatPump { return .underHeatPump }
            return .away
        }
    }

    public static func availableOptions(for room: Room) -> [ClimateExposure] {
        var options: [ClimateExposure] = [.away]
        guard room.placement == .indoor else { return options }
        if room.hasHeating { options.append(.nearHeating) }
        if room.hasAirConditioning { options.append(.underAC) }
        if room.hasHeatPump { options.append(.underHeatPump) }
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
    public var size: PlantSize
    public var hasDrainageSaucer: Bool
    public var lastFertilizedAt: Date?
    public var lastPreventiveTreatmentAt: Date?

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
        climateExposure: ClimateExposure = .away,
        size: PlantSize = .medium,
        hasDrainageSaucer: Bool = false,
        lastFertilizedAt: Date? = nil,
        lastPreventiveTreatmentAt: Date? = nil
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
        self.size = size
        self.hasDrainageSaucer = hasDrainageSaucer
        self.lastFertilizedAt = lastFertilizedAt
        self.lastPreventiveTreatmentAt = lastPreventiveTreatmentAt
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
