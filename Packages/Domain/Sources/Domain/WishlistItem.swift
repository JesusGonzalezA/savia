import Foundation

/// Especie guardada en la lista de deseos desde el Escáner / Pokédex botánica (@REQ-053).
public struct WishlistItem: Identifiable, Sendable, Equatable, Codable {
    public let id: UUID
    public let species: Species
    public var photoData: Data?
    public var note: String?
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        species: Species,
        photoData: Data? = nil,
        note: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.species = species
        self.photoData = photoData
        self.note = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.createdAt = createdAt
    }
}
