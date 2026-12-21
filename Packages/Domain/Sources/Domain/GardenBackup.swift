import Foundation

/// Copia de seguridad legible en JSON sin blobs binarios de fotos ni dirección exacta.
public struct GardenBackup: Sendable, Equatable, Codable {
    public let schemaVersion: Int
    public let exportedAt: Date
    public let house: House?
    public let rooms: [Room]
    public let plants: [Plant]
    public let diagnoses: [DiagnosisRecord]
    public let wishlist: [WishlistItem]
    public let discoveredSpecies: [String]

    public init(
        schemaVersion: Int = 1,
        exportedAt: Date = Date(),
        house: House?,
        rooms: [Room],
        plants: [Plant],
        diagnoses: [DiagnosisRecord],
        wishlist: [WishlistItem] = [],
        discoveredSpecies: [String] = []
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.house = house
        self.rooms = rooms
        self.plants = plants.map { plant in
            var copy = plant
            copy.photoData = nil
            return copy
        }
        self.diagnoses = diagnoses.map { record in
            var copy = record
            copy.initialPhotoData = nil
            copy.controlPhotoData = nil
            return copy
        }
        self.wishlist = wishlist.map { item in
            var copy = item
            copy.photoData = nil
            return copy
        }
        self.discoveredSpecies = discoveredSpecies.sorted()
    }
}

public enum GardenBackupExporter {
    public static func encodeJSON(
        house: House?,
        rooms: [Room],
        plants: [Plant],
        diagnoses: [DiagnosisRecord],
        wishlist: [WishlistItem] = [],
        discoveredSpecies: [String] = [],
        exportedAt: Date = Date()
    ) throws -> Data {
        let backup = GardenBackup(
            exportedAt: exportedAt,
            house: house,
            rooms: rooms,
            plants: plants,
            diagnoses: diagnoses,
            wishlist: wishlist,
            discoveredSpecies: discoveredSpecies
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }
}
