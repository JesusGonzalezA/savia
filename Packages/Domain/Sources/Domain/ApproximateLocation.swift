import Foundation

public enum DomainError: Error, Sendable, Equatable {
    case invalidCoordinates
}

/// Ubicación aproximada (~1 km, redondeada a 2 decimales) para proteger la privacidad.
/// Nunca almacena coordenadas exactas ni direcciones postales.
public struct ApproximateLocation: Sendable, Equatable, Hashable, Codable {
    public let latitude: Double
    public let longitude: Double
    public let zoneLabel: String

    public init(exactLatitude: Double, exactLongitude: Double, zoneLabel: String) throws {
        guard (-90.0...90.0).contains(exactLatitude),
              (-180.0...180.0).contains(exactLongitude) else {
            throw DomainError.invalidCoordinates
        }
        self.latitude = Self.roundToTwoDecimals(exactLatitude)
        self.longitude = Self.roundToTwoDecimals(exactLongitude)
        self.zoneLabel = zoneLabel.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var displayName: String {
        "\(zoneLabel) (zona aproximada)"
    }

    private static func roundToTwoDecimals(_ value: Double) -> Double {
        let rounded = (value * 100.0).rounded() / 100.0
        return rounded == 0 ? 0 : rounded
    }
}
