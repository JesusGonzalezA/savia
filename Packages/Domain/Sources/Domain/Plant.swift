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

    public init(
        id: UUID = UUID(),
        species: Species,
        nickname: String? = nil,
        roomID: UUID,
        photoData: Data? = nil,
        lastWateredAt: Date? = nil,
        nextWateringDate: Date? = nil,
        customWateringIntervalDays: Int? = nil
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
