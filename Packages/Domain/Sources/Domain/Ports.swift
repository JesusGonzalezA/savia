import Foundation

public struct DailyWeatherSummary: Sendable, Equatable, Codable {
    public let temperatureCelsius: Double
    public let minTemperatureCelsius: Double
    public let maxTemperatureCelsius: Double
    public let expectedRainMillimetersTomorrow: Double
    public let evapotranspirationMillimeters: Double
    public let relativeHumidityPercent: Double?

    public init(
        temperatureCelsius: Double,
        minTemperatureCelsius: Double? = nil,
        maxTemperatureCelsius: Double? = nil,
        expectedRainMillimetersTomorrow: Double,
        evapotranspirationMillimeters: Double,
        relativeHumidityPercent: Double? = nil
    ) {
        self.temperatureCelsius = temperatureCelsius
        self.minTemperatureCelsius = minTemperatureCelsius ?? (temperatureCelsius - 4.0)
        self.maxTemperatureCelsius = maxTemperatureCelsius ?? (temperatureCelsius + 4.0)
        self.expectedRainMillimetersTomorrow = expectedRainMillimetersTomorrow
        self.evapotranspirationMillimeters = evapotranspirationMillimeters
        self.relativeHumidityPercent = relativeHumidityPercent
    }
}

public protocol WeatherProvider: Sendable {
    func forecast(for location: ApproximateLocation) async throws -> DailyWeatherSummary
}

public enum CurrentLocationError: Error, Sendable, Equatable {
    case permissionDenied
    case unavailable
}

public protocol CurrentLocationProvider: Sendable {
    func requestApproximateLocation() async throws -> ApproximateLocation
}

public enum HeadingError: Error, Sendable, Equatable {
    case unavailable
    case timedOut
}

public protocol HeadingProvider: Sendable {
    func currentHeadingDegrees() async throws -> Double
}

public struct DailyReminderSettings: Sendable, Equatable, Codable {
    public var isEnabled: Bool
    public var hour: Int
    public var minute: Int

    public init(isEnabled: Bool = false, hour: Int = 9, minute: Int = 0) {
        self.isEnabled = isEnabled
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
    }
}

public enum NotificationAuthorizationStatus: Sendable, Equatable {
    case authorized
    case denied
    case notDetermined
}

public struct ScheduledNotificationDay: Sendable, Equatable {
    public let date: Date
    public let count: Int

    public init(date: Date, count: Int) {
        self.date = date
        self.count = count
    }
}

public protocol NotificationScheduler: Sendable {
    func loadSettings() async -> DailyReminderSettings
    func updateSettings(_ settings: DailyReminderSettings, pendingTodayCount: Int) async -> NotificationAuthorizationStatus
    func syncPendingCount(_ count: Int) async
    func syncUpcomingSchedule(_ days: [ScheduledNotificationDay]) async
}

public extension NotificationScheduler {
    func syncUpcomingSchedule(_ days: [ScheduledNotificationDay]) async {
        await syncPendingCount(days.first?.count ?? 0)
    }
}

public struct LocationSearchResult: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let displayTitle: String
    public let zoneLabel: String
    public let latitude: Double
    public let longitude: Double

    public init(
        id: UUID = UUID(),
        displayTitle: String,
        zoneLabel: String,
        latitude: Double,
        longitude: Double
    ) {
        self.id = id
        self.displayTitle = displayTitle
        self.zoneLabel = zoneLabel
        self.latitude = latitude
        self.longitude = longitude
    }
}

public enum LocationSearchError: Error, Sendable, Equatable {
    case notFound
    case offline
}

public protocol LocationGeocoder: Sendable {
    func search(query: String) async throws -> [LocationSearchResult]
}

public enum RoomDeletionStrategy: Sendable, Equatable {
    case deletePlants
    case movePlants(toRoom: UUID)
}

public protocol GardenRepository: Sendable {
    func fetchHouse() async -> House?
    func createHouse(_ house: House) async throws
    func updateHouse(_ house: House) async throws
    func deleteHouse() async

    func fetchRooms() async -> [Room]
    func addRoom(_ room: Room) async throws
    func updateRoom(_ room: Room) async throws
    func deleteRoom(id: UUID, strategy: RoomDeletionStrategy) async throws

    func fetchPlants(inRoom roomID: UUID?) async -> [Plant]
    func addPlant(_ plant: Plant) async throws
    func updatePlant(_ plant: Plant) async throws
    func movePlant(id: UUID, toRoom destinationRoomID: UUID) async throws
    func deletePlant(id: UUID) async

    func fetchDiagnoses(forPlant plantID: UUID?) async -> [DiagnosisRecord]
    func saveDiagnosis(_ record: DiagnosisRecord) async throws
    func updateDiagnosis(_ record: DiagnosisRecord) async throws

    func fetchCareGuide(forScientificName scientificName: String) async -> CareGuide?
    func saveCareGuide(_ guide: CareGuide) async throws

    func fetchWishlist() async -> [WishlistItem]
    func saveWishlistItem(_ item: WishlistItem) async throws
    func deleteWishlistItem(id: UUID) async
    func deleteAllWishlist() async

    func fetchDiscoveredSpeciesKeys() async -> Set<String>
    func markSpeciesDiscovered(_ scientificName: String) async throws
    func clearDiscoveredSpecies() async

    func fetchWateringHistory(forPlant plantID: UUID?) async -> [WateringHistoryEvent]
    func recordWateringEvent(_ event: WateringHistoryEvent) async throws
    func updateWateringEvent(_ event: WateringHistoryEvent) async throws
    func deleteWateringEvent(id: UUID) async
}

public actor InMemoryGardenRepository: GardenRepository {
    private var house: House?
    private var rooms: [Room] = []
    private var plants: [Plant] = []
    private var diagnoses: [DiagnosisRecord] = []
    private var careGuides: [String: CareGuide] = [:]
    private var wishlist: [WishlistItem] = []
    private var discoveredSpeciesKeys: Set<String> = []
    private var wateringHistory: [WateringHistoryEvent] = []

    public init() {}

    public func fetchHouse() -> House? {
        house
    }

    public func createHouse(_ house: House) throws {
        guard self.house == nil else {
            throw HouseValidationError.houseAlreadyExists
        }
        self.house = house
    }

    public func updateHouse(_ house: House) throws {
        guard self.house != nil else {
            throw RoomValidationError.houseNotFound
        }
        self.house = house
    }

    public func deleteHouse() {
        self.house = nil
        self.rooms = []
        self.plants = []
        self.diagnoses = []
        self.careGuides = [:]
        self.wishlist = []
        self.discoveredSpeciesKeys = []
        self.wateringHistory = []
    }

    public func fetchRooms() -> [Room] {
        rooms
    }

    public func addRoom(_ room: Room) throws {
        guard house != nil else {
            throw RoomValidationError.houseNotFound
        }
        let targetKey = Self.normalizedKey(room.name)
        if let existing = rooms.first(where: { Self.normalizedKey($0.name) == targetKey }) {
            throw RoomValidationError.duplicateName(existing: existing.name)
        }
        rooms.append(room)
    }

    public func updateRoom(_ room: Room) throws {
        guard let index = rooms.firstIndex(where: { $0.id == room.id }) else {
            throw PlantValidationError.roomNotFound
        }
        let targetKey = Self.normalizedKey(room.name)
        if let existing = rooms.first(where: { $0.id != room.id && Self.normalizedKey($0.name) == targetKey }) {
            throw RoomValidationError.duplicateName(existing: existing.name)
        }
        rooms[index] = room
    }

    public func deleteRoom(id: UUID, strategy: RoomDeletionStrategy = .deletePlants) throws {
        switch strategy {
        case .deletePlants:
            let deletedPlantIDs = Set(plants.filter { $0.roomID == id }.map(\.id))
            plants.removeAll { $0.roomID == id }
            diagnoses.removeAll { deletedPlantIDs.contains($0.plantID) }
        case .movePlants(let destinationRoomID):
            guard destinationRoomID != id else {
                throw PlantValidationError.cannotMoveToSameRoom
            }
            guard let destination = rooms.first(where: { $0.id == destinationRoomID }) else {
                throw PlantValidationError.roomNotFound
            }
            for index in plants.indices where plants[index].roomID == id {
                plants[index].roomID = destinationRoomID
                Self.normalizeMovedPlant(&plants[index], destination: destination)
            }
        }
        rooms.removeAll { $0.id == id }
        for index in rooms.indices where rooms[index].shadedByRoomID == id {
            rooms[index].shadedByRoomID = nil
        }
    }

    public func fetchPlants(inRoom roomID: UUID? = nil) -> [Plant] {
        guard let roomID else { return plants }
        return plants.filter { $0.roomID == roomID }
    }

    public func addPlant(_ plant: Plant) throws {
        guard rooms.contains(where: { $0.id == plant.roomID }) else {
            throw PlantValidationError.roomNotFound
        }
        plants.append(plant)
    }

    public func updatePlant(_ plant: Plant) throws {
        guard let index = plants.firstIndex(where: { $0.id == plant.id }) else {
            throw PlantValidationError.plantNotFound
        }
        guard rooms.contains(where: { $0.id == plant.roomID }) else {
            throw PlantValidationError.roomNotFound
        }
        plants[index] = plant
    }

    public func movePlant(id: UUID, toRoom destinationRoomID: UUID) throws {
        guard let index = plants.firstIndex(where: { $0.id == id }) else {
            throw PlantValidationError.plantNotFound
        }
        guard let destination = rooms.first(where: { $0.id == destinationRoomID }) else {
            throw PlantValidationError.roomNotFound
        }
        plants[index].roomID = destinationRoomID
        Self.normalizeMovedPlant(&plants[index], destination: destination)
    }

    public func deletePlant(id: UUID) {
        plants.removeAll { $0.id == id }
        diagnoses.removeAll { $0.plantID == id }
    }

    public func fetchDiagnoses(forPlant plantID: UUID? = nil) -> [DiagnosisRecord] {
        guard let plantID else { return diagnoses.sorted { $0.createdAt > $1.createdAt } }
        return diagnoses.filter { $0.plantID == plantID }.sorted { $0.createdAt > $1.createdAt }
    }

    public func saveDiagnosis(_ record: DiagnosisRecord) throws {
        guard plants.contains(where: { $0.id == record.plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        diagnoses.append(record)
    }

    public func updateDiagnosis(_ record: DiagnosisRecord) throws {
        guard let index = diagnoses.firstIndex(where: { $0.id == record.id }) else {
            throw DiagnosisValidationError.diagnosisNotFound
        }
        diagnoses[index] = record
    }

    public func fetchCareGuide(forScientificName scientificName: String) -> CareGuide? {
        careGuides[Self.normalizedKey(scientificName)]
    }

    public func saveCareGuide(_ guide: CareGuide) throws {
        careGuides[Self.normalizedKey(guide.speciesScientificName)] = guide
    }

    public func fetchWishlist() -> [WishlistItem] {
        wishlist.sorted { $0.createdAt > $1.createdAt }
    }

    public func saveWishlistItem(_ item: WishlistItem) throws {
        let key = Self.normalizedKey(item.species.scientificName)
        if let index = wishlist.firstIndex(where: { Self.normalizedKey($0.species.scientificName) == key }) {
            let existing = wishlist[index]
            wishlist[index] = WishlistItem(
                id: existing.id,
                species: item.species,
                photoData: item.photoData ?? existing.photoData,
                note: item.note ?? existing.note,
                createdAt: existing.createdAt
            )
        } else {
            wishlist.append(item)
        }
    }

    public func deleteWishlistItem(id: UUID) {
        wishlist.removeAll { $0.id == id }
    }

    public func deleteAllWishlist() {
        wishlist.removeAll()
    }

    public func fetchDiscoveredSpeciesKeys() -> Set<String> {
        discoveredSpeciesKeys
    }

    public func markSpeciesDiscovered(_ scientificName: String) throws {
        let key = Self.normalizedKey(scientificName)
        guard !key.isEmpty else { return }
        discoveredSpeciesKeys.insert(key)
    }

    public func clearDiscoveredSpecies() {
        discoveredSpeciesKeys.removeAll()
    }

    public func fetchWateringHistory(forPlant plantID: UUID? = nil) -> [WateringHistoryEvent] {
        let filtered = plantID == nil
            ? wateringHistory
            : wateringHistory.filter { $0.plantID == plantID }
        return filtered.sorted { $0.date > $1.date }
    }

    public func recordWateringEvent(_ event: WateringHistoryEvent) throws {
        wateringHistory.append(event)
    }

    public func updateWateringEvent(_ event: WateringHistoryEvent) throws {
        if let index = wateringHistory.firstIndex(where: { $0.id == event.id }) {
            wateringHistory[index] = event
        } else {
            wateringHistory.append(event)
        }
    }

    public func deleteWateringEvent(id: UUID) {
        wateringHistory.removeAll { $0.id == id }
    }

    private static func normalizeMovedPlant(_ plant: inout Plant, destination: Room) {
        if (destination.placement == .outdoor) != plant.lightExposure.isOutdoor {
            plant.lightExposure = PlantLightExposure.defaultValue(for: destination.placement)
        }
        plant.climateExposure = plant.climateExposure.clamped(for: destination)
    }

    private static func normalizedKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
