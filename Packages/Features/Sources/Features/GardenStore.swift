import Adapters
import Domain
import Foundation
import Observation

@MainActor
@Observable
public final class GardenStore {
    public private(set) var house: House?
    public private(set) var rooms: [Room] = []
    public private(set) var plants: [Plant] = []
    public private(set) var plantNetSuffix: String?
    public private(set) var geminiSuffix: String?

    private let repository: any GardenRepository
    private let geocoder: any LocationGeocoder
    private let secretStore: any SecretStore

    public init(
        repository: any GardenRepository,
        geocoder: any LocationGeocoder,
        secretStore: any SecretStore
    ) {
        self.repository = repository
        self.geocoder = geocoder
        self.secretStore = secretStore
    }

    public func load() async {
        house = await repository.fetchHouse()
        rooms = await repository.fetchRooms()
        plants = await repository.fetchPlants(inRoom: nil)
        plantNetSuffix = await secretStore.maskedSuffix(for: .plantNet)
        geminiSuffix = await secretStore.maskedSuffix(for: .gemini)
    }

    public func plantCount(in roomID: UUID) -> Int {
        plants.filter { $0.roomID == roomID }.count
    }

    public func searchLocation(query: String) async throws -> [LocationSearchResult] {
        try await geocoder.search(query: query)
    }

    public func createHouse(name: String, location: ApproximateLocation) async throws {
        let newHouse = try House(name: name, location: location)
        try await repository.createHouse(newHouse)
        await load()
    }

    public func updateHouse(name: String, location: ApproximateLocation) async throws {
        guard let current = house else {
            throw RoomValidationError.houseNotFound
        }
        let updated = try House(id: current.id, name: name, location: location)
        try await repository.updateHouse(updated)
        await load()
    }

    public func deleteHouse() async {
        await repository.deleteHouse()
        await load()
    }

    public func addRoom(_ room: Room) async throws {
        try await repository.addRoom(room)
        await load()
    }

    public func updateRoom(_ room: Room) async throws {
        try await repository.updateRoom(room)
        await load()
    }

    public func deleteRoom(id: UUID, strategy: RoomDeletionStrategy) async throws {
        try await repository.deleteRoom(id: id, strategy: strategy)
        await load()
    }

    public func saveSecret(_ value: String, for key: SecretKey) async throws {
        try await secretStore.save(value, for: key)
        await load()
    }

    public func deleteSecret(for key: SecretKey) async {
        await secretStore.delete(for: key)
        await load()
    }

    public func suffix(for key: SecretKey) -> String? {
        switch key {
        case .plantNet: plantNetSuffix
        case .gemini: geminiSuffix
        }
    }

    public static func userMessage(for error: Error) -> String {
        if let houseError = error as? HouseValidationError {
            return switch houseError {
            case .emptyName: "Ponle un nombre a tu casa"
            case .nameTooLong(let max): "El nombre puede tener como máximo \(max) caracteres"
            case .houseAlreadyExists: "Ya tienes una casa registrada. Edítala para cambiar sus datos"
            }
        }
        if let roomError = error as? RoomValidationError {
            return switch roomError {
            case .emptyName: "Ponle un nombre a la estancia"
            case .nameTooLong(let max): "El nombre puede tener como máximo \(max) caracteres"
            case .duplicateName(let existing): "Ya tienes una estancia llamada \(existing)"
            case .invalidOrientation: "Elige una orientación válida"
            case .houseNotFound: "Primero crea tu casa antes de añadir estancias"
            }
        }
        if let locationError = error as? LocationSearchError {
            return switch locationError {
            case .notFound: "No encontramos esa dirección. Prueba con tu ciudad o código postal"
            case .offline: "Sin conexión. Conéctate para buscar tu dirección"
            }
        }
        if let secretError = error as? SecretStoreError {
            return switch secretError {
            case .emptyValue: "Introduce una clave válida"
            case .storageFailure: "No se pudo guardar la clave en el Llavero"
            }
        }
        if let domainError = error as? DomainError {
            return switch domainError {
            case .invalidCoordinates: "Las coordenadas no son válidas"
            }
        }
        return "Ha ocurrido un problema inesperado. Inténtalo de nuevo"
    }
}
