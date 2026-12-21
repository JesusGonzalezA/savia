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

public enum SkyObstruction: String, Sendable, Equatable, Codable, CaseIterable {
    case openSky
    case streetOrBuildings
    case courtyardOrAwning

    public var displayName: String {
        switch self {
        case .openSky: "Despejada"
        case .streetOrBuildings: "Calle o edificios enfrente"
        case .courtyardOrAwning: "Patio interior o toldo"
        }
    }

    public var helpExplanation: String {
        switch self {
        case .openSky: "Sin edificios ni obstáculos altos delante"
        case .streetOrBuildings: "Edificios enfrente que recortan parte del sol"
        case .courtyardOrAwning: "Patio interior, toldo fijo o muy poca vista del cielo"
        }
    }

    public static func inferred(from legacyLight: LightLevel?, placement: RoomPlacement) -> SkyObstruction {
        guard let legacyLight else {
            return placement == .outdoor ? .openSky : .streetOrBuildings
        }
        return switch legacyLight {
        case .directSun, .bright: .openSky
        case .medium: .streetOrBuildings
        case .low: .courtyardOrAwning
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

    public static func fromHeadingDegrees(_ degrees: Double) -> Orientation {
        let normalized = ((degrees.truncatingRemainder(dividingBy: 360.0)) + 360.0)
            .truncatingRemainder(dividingBy: 360.0)
        let sector = Int(((normalized + 22.5).truncatingRemainder(dividingBy: 360.0)) / 45.0)
        return switch sector {
        case 0: .north
        case 1: .northeast
        case 2: .east
        case 3: .southeast
        case 4: .south
        case 5: .southwest
        case 6: .west
        default: .northwest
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
}

public struct RoomDraft: Sendable, Equatable {
    public var name: String
    public var placement: RoomPlacement?

    public init(name: String, placement: RoomPlacement?) {
        self.name = name
        self.placement = placement
    }

    public func missingRequiredFields() -> Set<RoomRequiredField> {
        var missing: Set<RoomRequiredField> = []
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.insert(.name)
        }
        if placement == nil {
            missing.insert(.placement)
        }
        return missing
    }
}

public struct Room: Identifiable, Sendable, Equatable, Codable {
    public static let maxNameLength = 30
    public static let defaultHeatingTemperatureCelsius: Double = 21.0
    public static let minHeatingTemperatureCelsius: Double = 16.0
    public static let maxHeatingTemperatureCelsius: Double = 26.0
    public static let defaultCoolingTemperatureCelsius: Double = 24.0
    public static let minCoolingTemperatureCelsius: Double = 19.0
    public static let maxCoolingTemperatureCelsius: Double = 28.0

    public let id: UUID
    public var name: String
    public private(set) var placement: RoomPlacement
    public var orientation: Orientation
    public var skyObstruction: SkyObstruction
    public var hasAirConditioning: Bool
    public var hasHeating: Bool
    public var hasHeatPump: Bool
    public var hasRetractableAwning: Bool
    public var isAwningDeployed: Bool
    public var shadedByRoomID: UUID?
    public var heatingTemperatureCelsius: Double {
        didSet {
            let clamped = Self.clampHeating(heatingTemperatureCelsius)
            if heatingTemperatureCelsius != clamped { heatingTemperatureCelsius = clamped }
        }
    }
    public var coolingTemperatureCelsius: Double {
        didSet {
            let clamped = Self.clampCooling(coolingTemperatureCelsius)
            if coolingTemperatureCelsius != clamped { coolingTemperatureCelsius = clamped }
        }
    }
    public var hasOpenableWindow: Bool
    public var perceivedHumidity: PerceivedHumidity

    public init(
        id: UUID = UUID(),
        name: String,
        placement: RoomPlacement,
        lightLevel: LightLevel? = nil,
        orientation: Orientation = .unknown,
        skyObstruction: SkyObstruction? = nil,
        hasAirConditioning: Bool = false,
        hasHeating: Bool = false,
        hasHeatPump: Bool = false,
        hasRetractableAwning: Bool = false,
        isAwningDeployed: Bool = false,
        shadedByRoomID: UUID? = nil,
        heatingTemperatureCelsius: Double = Room.defaultHeatingTemperatureCelsius,
        coolingTemperatureCelsius: Double = Room.defaultCoolingTemperatureCelsius,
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
        self.orientation = orientation
        self.skyObstruction = skyObstruction ?? SkyObstruction.inferred(from: lightLevel, placement: placement)
        self.hasAirConditioning = placement == .outdoor ? false : hasAirConditioning
        self.hasHeating = placement == .outdoor ? false : hasHeating
        self.hasHeatPump = placement == .outdoor ? false : hasHeatPump
        self.hasRetractableAwning = hasRetractableAwning
        self.isAwningDeployed = hasRetractableAwning ? isAwningDeployed : false
        self.shadedByRoomID = placement == .outdoor ? nil : shadedByRoomID
        self.heatingTemperatureCelsius = Self.clampHeating(heatingTemperatureCelsius)
        self.coolingTemperatureCelsius = Self.clampCooling(coolingTemperatureCelsius)
        self.hasOpenableWindow = placement == .outdoor ? false : hasOpenableWindow
        self.perceivedHumidity = placement == .outdoor ? .unspecified : perceivedHumidity
    }

    public var effectiveHasHeating: Bool {
        placement == .indoor && (hasHeating || hasHeatPump)
    }

    public var effectiveHasCooling: Bool {
        placement == .indoor && (hasAirConditioning || hasHeatPump)
    }

    public var lightLevel: LightLevel {
        LightCalculator.roomBaselineLight(room: self)
    }

    public var summaryText: String {
        "\(placement.displayName) · \(orientation.displayName) · \(skyObstruction.displayName)"
    }

    public mutating func setPlacement(_ newPlacement: RoomPlacement) {
        placement = newPlacement
        if newPlacement == .outdoor {
            hasAirConditioning = false
            hasHeating = false
            hasHeatPump = false
            hasOpenableWindow = false
            perceivedHumidity = .unspecified
            shadedByRoomID = nil
        }
    }

    public static func clampHeating(_ value: Double) -> Double {
        min(max(value, minHeatingTemperatureCelsius), maxHeatingTemperatureCelsius)
    }

    public static func clampCooling(_ value: Double) -> Double {
        min(max(value, minCoolingTemperatureCelsius), maxCoolingTemperatureCelsius)
    }
}
