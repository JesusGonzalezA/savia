import Foundation

public struct DailyWeatherSummary: Sendable, Equatable {
    public let temperatureCelsius: Double
    public let expectedRainMillimetersTomorrow: Double
    public let evapotranspirationMillimeters: Double

    public init(
        temperatureCelsius: Double,
        expectedRainMillimetersTomorrow: Double,
        evapotranspirationMillimeters: Double
    ) {
        self.temperatureCelsius = temperatureCelsius
        self.expectedRainMillimetersTomorrow = expectedRainMillimetersTomorrow
        self.evapotranspirationMillimeters = evapotranspirationMillimeters
    }
}

public protocol WeatherProvider: Sendable {
    func forecast(for location: ApproximateLocation) async throws -> DailyWeatherSummary
}

public protocol GardenRepository: Sendable {
    func fetchHouse() async -> House?
    func createHouse(_ house: House) async throws
    func updateHouse(_ house: House) async throws
    func deleteHouse() async

    func fetchRooms() async -> [Room]
    func addRoom(_ room: Room) async throws
    func deleteRoom(id: UUID) async
}

public actor InMemoryGardenRepository: GardenRepository {
    private var house: House?
    private var rooms: [Room] = []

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

    public func deleteRoom(id: UUID) {
        rooms.removeAll { $0.id == id }
    }

    private static func normalizedKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}
