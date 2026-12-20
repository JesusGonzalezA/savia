import Foundation

public enum HouseValidationError: Error, Sendable, Equatable {
    case emptyName
    case nameTooLong(max: Int)
    case houseAlreadyExists
}

public struct House: Identifiable, Sendable, Equatable, Codable {
    public static let maxNameLength = 40

    public let id: UUID
    public var name: String
    public var location: ApproximateLocation

    public init(id: UUID = UUID(), name: String, location: ApproximateLocation) throws {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw HouseValidationError.emptyName
        }
        guard cleaned.count <= Self.maxNameLength else {
            throw HouseValidationError.nameTooLong(max: Self.maxNameLength)
        }
        self.id = id
        self.name = cleaned
        self.location = location
    }
}
