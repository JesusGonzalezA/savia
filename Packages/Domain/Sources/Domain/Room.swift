import Foundation

public enum RoomPlacement: String, Sendable, Equatable, Codable, CaseIterable {
    case indoor
    case outdoor

    public var displayName: String {
        switch self {
        case .indoor: "Interior"
        case .outdoor: "Exterior"
        }
    }
}

public enum LightLevel: String, Sendable, Equatable, Codable, CaseIterable {
    case low
    case medium
    case bright
    case directSun

    public var displayName: String {
        switch self {
        case .low: "Poca luz"
        case .medium: "Luz media"
        case .bright: "Mucha luz"
        case .directSun: "Sol directo"
        }
    }

    public var shortName: String {
        switch self {
        case .low: "Poca"
        case .medium: "Media"
        case .bright: "Mucha"
        case .directSun: "Sol directo"
        }
    }

    public var helpExplanation: String {
        switch self {
        case .low: "Lejos de la ventana, se necesita luz para leer"
        case .medium: "Claridad todo el día, pero el sol no llega directo"
        case .bright: "Junto a una ventana muy luminosa"
        case .directSun: "El sol da de lleno varias horas al día"
        }
    }
}

public enum Orientation: String, Sendable, Equatable, Codable, CaseIterable {
    case north
    case south
    case east
    case west
    case northeast
    case northwest
    case southeast
    case southwest
    case unknown

    public var displayName: String {
        switch self {
        case .north: "Norte"
        case .south: "Sur"
        case .east: "Este"
        case .west: "Oeste"
        case .northeast: "Noreste"
        case .northwest: "Noroeste"
        case .southeast: "Sureste"
        case .southwest: "Suroeste"
        case .unknown: "Orientación desconocida"
        }
    }

    public static func parse(_ raw: String) throws -> Orientation {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)

        switch normalized {
        case "n", "norte": return .north
        case "s", "sur": return .south
        case "e", "este": return .east
        case "o", "oeste": return .west
        case "ne", "noreste": return .northeast
        case "no", "noroeste": return .northwest
        case "se", "sureste": return .southeast
        case "so", "suroeste": return .southwest
        case "no lo se", "desconocida", "orientacion desconocida": return .unknown
        default: throw RoomValidationError.invalidOrientation
        }
    }
}

public enum PerceivedHumidity: String, Sendable, Equatable, Codable, CaseIterable {
    case dry
    case normal
    case humid
    case unspecified

    public var displayName: String {
        switch self {
        case .dry: "Seca"
        case .normal: "Normal"
        case .humid: "Húmeda"
        case .unspecified: "Sin indicar"
        }
    }
}

public enum RoomValidationError: Error, Sendable, Equatable {
    case emptyName
    case nameTooLong(max: Int)
    case duplicateName(existing: String)
    case invalidOrientation
    case houseNotFound
}

public enum RoomRequiredField: Sendable, Equatable, Hashable {
    case name
    case placement
    case lightLevel
}

public struct RoomDraft: Sendable, Equatable {
    public var name: String
    public var placement: RoomPlacement?
    public var lightLevel: LightLevel?

    public init(name: String, placement: RoomPlacement?, lightLevel: LightLevel?) {
        self.name = name
        self.placement = placement
        self.lightLevel = lightLevel
    }

    public func missingRequiredFields() -> Set<RoomRequiredField> {
        var missing: Set<RoomRequiredField> = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.insert(.name)
        }
        if placement == nil {
            missing.insert(.placement)
        }
        if lightLevel == nil {
            missing.insert(.lightLevel)
        }
        return missing
    }
}

public struct Room: Identifiable, Sendable, Equatable, Codable {
    public static let maxNameLength = 30

    public let id: UUID
    public var name: String
    public private(set) var placement: RoomPlacement
    public var lightLevel: LightLevel
    public var orientation: Orientation
    public var hasAirConditioning: Bool
    public var hasHeating: Bool
    public var hasOpenableWindow: Bool
    public var perceivedHumidity: PerceivedHumidity

    public init(
        id: UUID = UUID(),
        name: String,
        placement: RoomPlacement,
        lightLevel: LightLevel,
        orientation: Orientation = .unknown,
        hasAirConditioning: Bool = false,
        hasHeating: Bool = false,
        hasOpenableWindow: Bool = false,
        perceivedHumidity: PerceivedHumidity = .unspecified
    ) throws {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw RoomValidationError.emptyName
        }
        guard cleaned.count <= Self.maxNameLength else {
            throw RoomValidationError.nameTooLong(max: Self.maxNameLength)
        }
        self.id = id
        self.name = cleaned
        self.placement = placement
        self.lightLevel = lightLevel
        self.orientation = orientation
        self.hasAirConditioning = placement == .outdoor ? false : hasAirConditioning
        self.hasHeating = placement == .outdoor ? false : hasHeating
        self.hasOpenableWindow = placement == .outdoor ? false : hasOpenableWindow
        self.perceivedHumidity = perceivedHumidity
    }

    public var summaryText: String {
        "\(placement.displayName) · \(orientation.displayName) · \(lightLevel.displayName)"
    }

    public mutating func setPlacement(_ newPlacement: RoomPlacement) {
        placement = newPlacement
        if newPlacement == .outdoor {
            hasAirConditioning = false
            hasHeating = false
            hasOpenableWindow = false
        }
    }
}
