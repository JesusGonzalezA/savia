#if canImport(SwiftData)
import Domain
import Foundation
import SwiftData

@Model
final class HouseRecord {
    @Attribute(.unique) var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var zoneLabel: String

    init(from house: House) {
        self.id = house.id
        self.name = house.name
        self.latitude = house.location.latitude
        self.longitude = house.location.longitude
        self.zoneLabel = house.location.zoneLabel
    }

    func toDomain() throws -> House {
        let location = try ApproximateLocation(
            exactLatitude: latitude,
            exactLongitude: longitude,
            zoneLabel: zoneLabel
        )
        return try House(id: id, name: name, location: location)
    }
}

@Model
final class RoomRecord {
    @Attribute(.unique) var id: UUID
    var name: String
    var placementRaw: String
    var lightLevelRaw: String
    var orientationRaw: String
    var skyObstructionRaw: String?
    var hasAirConditioning: Bool
    var hasHeating: Bool
    var hasHeatPump: Bool?
    var hasRetractableAwning: Bool?
    var isAwningDeployed: Bool?
    var shadedByRoomID: UUID?
    var heatingTemperatureCelsius: Double?
    var coolingTemperatureCelsius: Double?
    var hasOpenableWindow: Bool
    var perceivedHumidityRaw: String

    init(from room: Room) {
        self.id = room.id
        self.name = room.name
        self.placementRaw = room.placement.rawValue
        self.lightLevelRaw = room.lightLevel.rawValue
        self.orientationRaw = room.orientation.rawValue
        self.skyObstructionRaw = room.skyObstruction.rawValue
        self.hasAirConditioning = room.hasAirConditioning
        self.hasHeating = room.hasHeating
        self.hasHeatPump = room.hasHeatPump
        self.hasRetractableAwning = room.hasRetractableAwning
        self.isAwningDeployed = room.isAwningDeployed
        self.shadedByRoomID = room.shadedByRoomID
        self.heatingTemperatureCelsius = room.heatingTemperatureCelsius
        self.coolingTemperatureCelsius = room.coolingTemperatureCelsius
        self.hasOpenableWindow = room.hasOpenableWindow
        self.perceivedHumidityRaw = room.perceivedHumidity.rawValue
    }

    func apply(from room: Room) {
        self.name = room.name
        self.placementRaw = room.placement.rawValue
        self.lightLevelRaw = room.lightLevel.rawValue
        self.orientationRaw = room.orientation.rawValue
        self.skyObstructionRaw = room.skyObstruction.rawValue
        self.hasAirConditioning = room.hasAirConditioning
        self.hasHeating = room.hasHeating
        self.hasHeatPump = room.hasHeatPump
        self.hasRetractableAwning = room.hasRetractableAwning
        self.isAwningDeployed = room.isAwningDeployed
        self.shadedByRoomID = room.shadedByRoomID
        self.heatingTemperatureCelsius = room.heatingTemperatureCelsius
        self.coolingTemperatureCelsius = room.coolingTemperatureCelsius
        self.hasOpenableWindow = room.hasOpenableWindow
        self.perceivedHumidityRaw = room.perceivedHumidity.rawValue
    }

    func toDomain() throws -> Room {
        let placement = RoomPlacement(rawValue: placementRaw) ?? .indoor
        let legacyLight = LightLevel(rawValue: lightLevelRaw)
        let obstruction = skyObstructionRaw.flatMap(SkyObstruction.init(rawValue:))
            ?? SkyObstruction.inferred(from: legacyLight, placement: placement)
        return try Room(
            id: id,
            name: name,
            placement: placement,
            orientation: Orientation(rawValue: orientationRaw) ?? .unknown,
            skyObstruction: obstruction,
            hasAirConditioning: hasAirConditioning,
            hasHeating: hasHeating,
            hasHeatPump: hasHeatPump ?? false,
            hasRetractableAwning: hasRetractableAwning ?? false,
            isAwningDeployed: isAwningDeployed ?? false,
            shadedByRoomID: shadedByRoomID,
            heatingTemperatureCelsius: heatingTemperatureCelsius ?? Room.defaultHeatingTemperatureCelsius,
            coolingTemperatureCelsius: coolingTemperatureCelsius ?? Room.defaultCoolingTemperatureCelsius,
            hasOpenableWindow: hasOpenableWindow,
            perceivedHumidity: PerceivedHumidity(rawValue: perceivedHumidityRaw) ?? .unspecified
        )
    }
}

@Model
final class PlantRecord {
    @Attribute(.unique) var id: UUID
    var scientificName: String
    var commonName: String?
    var nickname: String?
    var roomID: UUID
    @Attribute(.externalStorage) var photoData: Data?
    var lastWateredAt: Date?
    var nextWateringDate: Date?
    var customWateringIntervalDays: Int?
    var lightExposureRaw: String?
    var lightCalibrationRaw: Int?
    var climateExposureRaw: String?
    var sizeRaw: String?
    var hasDrainageSaucer: Bool?
    var lastFertilizedAt: Date?
    var lastPreventiveTreatmentAt: Date?

    init(from plant: Plant) {
        self.id = plant.id
        self.scientificName = plant.species.scientificName
        self.commonName = plant.species.commonName
        self.nickname = plant.nickname
        self.roomID = plant.roomID
        self.photoData = plant.photoData
        self.lastWateredAt = plant.lastWateredAt
        self.nextWateringDate = plant.nextWateringDate
        self.customWateringIntervalDays = plant.customWateringIntervalDays
        self.lightExposureRaw = plant.lightExposure.rawValue
        self.lightCalibrationRaw = plant.lightCalibration.rawValue
        self.climateExposureRaw = plant.climateExposure.rawValue
        self.sizeRaw = plant.size.rawValue
        self.hasDrainageSaucer = plant.hasDrainageSaucer
        self.lastFertilizedAt = plant.lastFertilizedAt
        self.lastPreventiveTreatmentAt = plant.lastPreventiveTreatmentAt
    }

    func apply(from plant: Plant) {
        self.scientificName = plant.species.scientificName
        self.commonName = plant.species.commonName
        self.nickname = plant.nickname
        self.roomID = plant.roomID
        self.photoData = plant.photoData
        self.lastWateredAt = plant.lastWateredAt
        self.nextWateringDate = plant.nextWateringDate
        self.customWateringIntervalDays = plant.customWateringIntervalDays
        self.lightExposureRaw = plant.lightExposure.rawValue
        self.lightCalibrationRaw = plant.lightCalibration.rawValue
        self.climateExposureRaw = plant.climateExposure.rawValue
        self.sizeRaw = plant.size.rawValue
        self.hasDrainageSaucer = plant.hasDrainageSaucer
        self.lastFertilizedAt = plant.lastFertilizedAt
        self.lastPreventiveTreatmentAt = plant.lastPreventiveTreatmentAt
    }

    func toDomain() throws -> Plant {
        let species = try Species(scientificName: scientificName, commonName: commonName)
        return try Plant(
            id: id,
            species: species,
            nickname: nickname,
            roomID: roomID,
            photoData: photoData,
            lastWateredAt: lastWateredAt,
            nextWateringDate: nextWateringDate,
            customWateringIntervalDays: customWateringIntervalDays,
            lightExposure: lightExposureRaw.flatMap(PlantLightExposure.init(rawValue:)) ?? .nearWindow,
            lightCalibration: lightCalibrationRaw.flatMap(LightCalibration.init(rawValue:)) ?? .auto,
            climateExposure: climateExposureRaw.flatMap(ClimateExposure.init(rawValue:)) ?? .away,
            size: sizeRaw.flatMap(PlantSize.init(rawValue:)) ?? .medium,
            hasDrainageSaucer: hasDrainageSaucer ?? false,
            lastFertilizedAt: lastFertilizedAt,
            lastPreventiveTreatmentAt: lastPreventiveTreatmentAt
        )
    }
}

@Model
final class DiagnosisModel {
    @Attribute(.unique) var id: UUID
    var plantID: UUID
    var createdAt: Date
    var payloadJSON: Data
    @Attribute(.externalStorage) var initialPhotoData: Data?
    @Attribute(.externalStorage) var controlPhotoData: Data?
    var isResolved: Bool

    init(from record: DiagnosisRecord) throws {
        self.id = record.id
        self.plantID = record.plantID
        self.createdAt = record.createdAt
        var copy = record
        copy.initialPhotoData = nil
        copy.controlPhotoData = nil
        self.payloadJSON = try JSONEncoder().encode(copy)
        self.initialPhotoData = record.initialPhotoData
        self.controlPhotoData = record.controlPhotoData
        self.isResolved = record.isResolved
    }

    func apply(from record: DiagnosisRecord) throws {
        var copy = record
        copy.initialPhotoData = nil
        copy.controlPhotoData = nil
        self.payloadJSON = try JSONEncoder().encode(copy)
        self.initialPhotoData = record.initialPhotoData
        self.controlPhotoData = record.controlPhotoData
        self.isResolved = record.isResolved
    }

    func toDomain() throws -> DiagnosisRecord {
        var record = try JSONDecoder().decode(DiagnosisRecord.self, from: payloadJSON)
        record.initialPhotoData = initialPhotoData
        record.controlPhotoData = controlPhotoData
        record.isResolved = isResolved
        return record
    }
}

@Model
final class CareGuideRecord {
    @Attribute(.unique) var normalizedKey: String
    var speciesScientificName: String
    var lightSummary: String
    var wateringSummary: String
    var humiditySummary: String
    var temperatureSummary: String
    var toxicToPets: Bool
    var sourceRaw: String

    init(normalizedKey: String, from guide: CareGuide) {
        self.normalizedKey = normalizedKey
        self.speciesScientificName = guide.speciesScientificName
        self.lightSummary = guide.lightSummary
        self.wateringSummary = guide.wateringSummary
        self.humiditySummary = guide.humiditySummary
        self.temperatureSummary = guide.temperatureSummary
        self.toxicToPets = guide.toxicToPets
        self.sourceRaw = guide.source.rawValue
    }

    func apply(from guide: CareGuide) {
        self.speciesScientificName = guide.speciesScientificName
        self.lightSummary = guide.lightSummary
        self.wateringSummary = guide.wateringSummary
        self.humiditySummary = guide.humiditySummary
        self.temperatureSummary = guide.temperatureSummary
        self.toxicToPets = guide.toxicToPets
        self.sourceRaw = guide.source.rawValue
    }

    func toDomain() -> CareGuide {
        CareGuide(
            speciesScientificName: speciesScientificName,
            lightSummary: lightSummary,
            wateringSummary: wateringSummary,
            humiditySummary: humiditySummary,
            temperatureSummary: temperatureSummary,
            toxicToPets: toxicToPets,
            source: CareGuideSource(rawValue: sourceRaw) ?? .cachedAI
        )
    }
}

@Model
final class WishlistRecord {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var normalizedSpeciesKey: String
    var scientificName: String
    var commonName: String?
    @Attribute(.externalStorage) var photoData: Data?
    var note: String?
    var createdAt: Date

    init(normalizedSpeciesKey: String, from item: WishlistItem) {
        self.id = item.id
        self.normalizedSpeciesKey = normalizedSpeciesKey
        self.scientificName = item.species.scientificName
        self.commonName = item.species.commonName
        self.photoData = item.photoData
        self.note = item.note
        self.createdAt = item.createdAt
    }

    func apply(from item: WishlistItem) {
        self.scientificName = item.species.scientificName
        self.commonName = item.species.commonName
        self.photoData = item.photoData ?? self.photoData
        self.note = item.note ?? self.note
    }

    func toDomain() throws -> WishlistItem {
        let species = try Species(scientificName: scientificName, commonName: commonName)
        return WishlistItem(
            id: id,
            species: species,
            photoData: photoData,
            note: note,
            createdAt: createdAt
        )
    }
}

@Model
final class DiscoveredSpeciesRecord {
    @Attribute(.unique) var normalizedSpeciesKey: String
    var discoveredAt: Date

    init(normalizedSpeciesKey: String, discoveredAt: Date = Date()) {
        self.normalizedSpeciesKey = normalizedSpeciesKey
        self.discoveredAt = discoveredAt
    }
}

@Model
final class WateringHistoryRecord {
    @Attribute(.unique) var id: UUID
    var plantID: UUID
    var date: Date
    var kindRaw: String
    var amountMilliliters: Int?
    var intervalDaysUsed: Int?

    init(from event: WateringHistoryEvent) {
        self.id = event.id
        self.plantID = event.plantID
        self.date = event.date
        self.kindRaw = event.kind.rawValue
        self.amountMilliliters = event.amountMilliliters
        self.intervalDaysUsed = event.intervalDaysUsed
    }

    func toDomain() -> WateringHistoryEvent? {
        guard let kind = WateringEventKind(rawValue: kindRaw) else { return nil }
        return WateringHistoryEvent(
            id: id,
            plantID: plantID,
            date: date,
            kind: kind,
            amountMilliliters: amountMilliliters,
            intervalDaysUsed: intervalDaysUsed
        )
    }
}

/// Repositorio local persistente basado en SwiftData (#21).
@ModelActor
public actor SwiftDataGardenRepository: GardenRepository {
    public static func makePersistent() throws -> SwiftDataGardenRepository {
        let schema = Schema([HouseRecord.self, RoomRecord.self, PlantRecord.self, DiagnosisModel.self, CareGuideRecord.self, WishlistRecord.self, DiscoveredSpeciesRecord.self, WateringHistoryRecord.self])
        let configuration = ModelConfiguration("Savia", schema: schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return SwiftDataGardenRepository(modelContainer: container)
    }

    public static func makeInMemoryForTesting() throws -> SwiftDataGardenRepository {
        let schema = Schema([HouseRecord.self, RoomRecord.self, PlantRecord.self, DiagnosisModel.self, CareGuideRecord.self, WishlistRecord.self, DiscoveredSpeciesRecord.self, WateringHistoryRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        return SwiftDataGardenRepository(modelContainer: container)
    }

    public func fetchHouse() -> House? {
        let descriptor = FetchDescriptor<HouseRecord>()
        guard let record = try? modelContext.fetch(descriptor).first else { return nil }
        return try? record.toDomain()
    }

    public func createHouse(_ house: House) throws {
        let existing = try modelContext.fetch(FetchDescriptor<HouseRecord>())
        guard existing.isEmpty else {
            throw HouseValidationError.houseAlreadyExists
        }
        modelContext.insert(HouseRecord(from: house))
        try modelContext.save()
    }

    public func updateHouse(_ house: House) throws {
        let existing = try modelContext.fetch(FetchDescriptor<HouseRecord>())
        guard let record = existing.first else {
            throw RoomValidationError.houseNotFound
        }
        record.name = house.name
        record.latitude = house.location.latitude
        record.longitude = house.location.longitude
        record.zoneLabel = house.location.zoneLabel
        try modelContext.save()
    }

    public func deleteHouse() {
        if let houses = try? modelContext.fetch(FetchDescriptor<HouseRecord>()) {
            houses.forEach { modelContext.delete($0) }
        }
        if let rooms = try? modelContext.fetch(FetchDescriptor<RoomRecord>()) {
            rooms.forEach { modelContext.delete($0) }
        }
        if let plants = try? modelContext.fetch(FetchDescriptor<PlantRecord>()) {
            plants.forEach { modelContext.delete($0) }
        }
        if let diagnoses = try? modelContext.fetch(FetchDescriptor<DiagnosisModel>()) {
            diagnoses.forEach { modelContext.delete($0) }
        }
        if let guides = try? modelContext.fetch(FetchDescriptor<CareGuideRecord>()) {
            guides.forEach { modelContext.delete($0) }
        }
        if let wishlist = try? modelContext.fetch(FetchDescriptor<WishlistRecord>()) {
            wishlist.forEach { modelContext.delete($0) }
        }
        if let discovered = try? modelContext.fetch(FetchDescriptor<DiscoveredSpeciesRecord>()) {
            discovered.forEach { modelContext.delete($0) }
        }
        try? modelContext.save()
    }

    public func fetchRooms() -> [Room] {
        guard let records = try? modelContext.fetch(FetchDescriptor<RoomRecord>()) else { return [] }
        return records.compactMap { try? $0.toDomain() }
    }

    public func addRoom(_ room: Room) throws {
        let houses = try modelContext.fetch(FetchDescriptor<HouseRecord>())
        guard !houses.isEmpty else {
            throw RoomValidationError.houseNotFound
        }
        let targetKey = Self.normalizedKey(room.name)
        let existingRooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        if let existing = existingRooms.first(where: { Self.normalizedKey($0.name) == targetKey }) {
            throw RoomValidationError.duplicateName(existing: existing.name)
        }
        modelContext.insert(RoomRecord(from: room))
        try modelContext.save()
    }

    public func updateRoom(_ room: Room) throws {
        let existingRooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        guard let record = existingRooms.first(where: { $0.id == room.id }) else {
            throw PlantValidationError.roomNotFound
        }
        let targetKey = Self.normalizedKey(room.name)
        if let collision = existingRooms.first(where: { $0.id != room.id && Self.normalizedKey($0.name) == targetKey }) {
            throw RoomValidationError.duplicateName(existing: collision.name)
        }
        record.apply(from: room)
        try modelContext.save()
    }

    public func deleteRoom(id: UUID, strategy: RoomDeletionStrategy = .deletePlants) throws {
        let allRooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        let allPlants = try modelContext.fetch(FetchDescriptor<PlantRecord>())

        switch strategy {
        case .deletePlants:
            let deletedIDs = Set(allPlants.filter { $0.roomID == id }.map(\.id))
            for plant in allPlants where plant.roomID == id {
                modelContext.delete(plant)
            }
            if let diagnoses = try? modelContext.fetch(FetchDescriptor<DiagnosisModel>()) {
                for diag in diagnoses where deletedIDs.contains(diag.plantID) {
                    modelContext.delete(diag)
                }
            }
        case .movePlants(let destinationRoomID):
            guard destinationRoomID != id else {
                throw PlantValidationError.cannotMoveToSameRoom
            }
            guard let destinationRecord = allRooms.first(where: { $0.id == destinationRoomID }) else {
                throw PlantValidationError.roomNotFound
            }
            let destinationDomain = try destinationRecord.toDomain()
            for plant in allPlants where plant.roomID == id {
                plant.roomID = destinationRoomID
                Self.normalizeMovedPlantRecord(plant, destination: destinationDomain)
            }
        }

        for other in allRooms where other.shadedByRoomID == id {
            other.shadedByRoomID = nil
        }
        if let target = allRooms.first(where: { $0.id == id }) {
            modelContext.delete(target)
        }
        try modelContext.save()
    }

    public func fetchPlants(inRoom roomID: UUID? = nil) -> [Plant] {
        guard let records = try? modelContext.fetch(FetchDescriptor<PlantRecord>()) else { return [] }
        let filtered = roomID.map { id in records.filter { $0.roomID == id } } ?? records
        return filtered.compactMap { try? $0.toDomain() }
    }

    public func addPlant(_ plant: Plant) throws {
        let rooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        guard rooms.contains(where: { $0.id == plant.roomID }) else {
            throw PlantValidationError.roomNotFound
        }
        modelContext.insert(PlantRecord(from: plant))
        try modelContext.save()
    }

    public func updatePlant(_ plant: Plant) throws {
        let plants = try modelContext.fetch(FetchDescriptor<PlantRecord>())
        guard let record = plants.first(where: { $0.id == plant.id }) else {
            throw PlantValidationError.plantNotFound
        }
        let rooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        guard rooms.contains(where: { $0.id == plant.roomID }) else {
            throw PlantValidationError.roomNotFound
        }
        record.apply(from: plant)
        try modelContext.save()
    }

    public func movePlant(id: UUID, toRoom destinationRoomID: UUID) throws {
        let plants = try modelContext.fetch(FetchDescriptor<PlantRecord>())
        guard let record = plants.first(where: { $0.id == id }) else {
            throw PlantValidationError.plantNotFound
        }
        let rooms = try modelContext.fetch(FetchDescriptor<RoomRecord>())
        guard let destinationRecord = rooms.first(where: { $0.id == destinationRoomID }) else {
            throw PlantValidationError.roomNotFound
        }
        record.roomID = destinationRoomID
        Self.normalizeMovedPlantRecord(record, destination: try destinationRecord.toDomain())
        try modelContext.save()
    }

    public func deletePlant(id: UUID) {
        if let plants = try? modelContext.fetch(FetchDescriptor<PlantRecord>()),
           let record = plants.first(where: { $0.id == id }) {
            modelContext.delete(record)
        }
        if let diagnoses = try? modelContext.fetch(FetchDescriptor<DiagnosisModel>()) {
            for diag in diagnoses where diag.plantID == id {
                modelContext.delete(diag)
            }
        }
        try? modelContext.save()
    }

    public func fetchDiagnoses(forPlant plantID: UUID? = nil) -> [DiagnosisRecord] {
        guard let records = try? modelContext.fetch(FetchDescriptor<DiagnosisModel>()) else { return [] }
        let filtered = plantID.map { id in records.filter { $0.plantID == id } } ?? records
        return filtered.compactMap { try? $0.toDomain() }.sorted { $0.createdAt > $1.createdAt }
    }

    public func saveDiagnosis(_ record: DiagnosisRecord) throws {
        let plants = try modelContext.fetch(FetchDescriptor<PlantRecord>())
        guard plants.contains(where: { $0.id == record.plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        modelContext.insert(try DiagnosisModel(from: record))
        try modelContext.save()
    }

    public func updateDiagnosis(_ record: DiagnosisRecord) throws {
        let records = try modelContext.fetch(FetchDescriptor<DiagnosisModel>())
        guard let existing = records.first(where: { $0.id == record.id }) else {
            throw DiagnosisValidationError.diagnosisNotFound
        }
        try existing.apply(from: record)
        try modelContext.save()
    }

    public func fetchCareGuide(forScientificName scientificName: String) -> CareGuide? {
        let key = Self.normalizedKey(scientificName)
        guard let records = try? modelContext.fetch(FetchDescriptor<CareGuideRecord>()),
              let match = records.first(where: { $0.normalizedKey == key }) else {
            return nil
        }
        return match.toDomain()
    }

    public func saveCareGuide(_ guide: CareGuide) throws {
        let key = Self.normalizedKey(guide.speciesScientificName)
        let existing = try modelContext.fetch(FetchDescriptor<CareGuideRecord>())
        if let match = existing.first(where: { $0.normalizedKey == key }) {
            match.apply(from: guide)
        } else {
            modelContext.insert(CareGuideRecord(normalizedKey: key, from: guide))
        }
        try modelContext.save()
    }

    public func fetchWishlist() -> [WishlistItem] {
        guard let records = try? modelContext.fetch(FetchDescriptor<WishlistRecord>()) else { return [] }
        return records.compactMap { try? $0.toDomain() }.sorted { $0.createdAt > $1.createdAt }
    }

    public func saveWishlistItem(_ item: WishlistItem) throws {
        let key = Self.normalizedKey(item.species.scientificName)
        let existing = try modelContext.fetch(FetchDescriptor<WishlistRecord>())
        if let match = existing.first(where: { $0.normalizedSpeciesKey == key }) {
            match.apply(from: item)
        } else {
            modelContext.insert(WishlistRecord(normalizedSpeciesKey: key, from: item))
        }
        try modelContext.save()
    }

    public func deleteWishlistItem(id: UUID) {
        if let records = try? modelContext.fetch(FetchDescriptor<WishlistRecord>()),
           let match = records.first(where: { $0.id == id }) {
            modelContext.delete(match)
            try? modelContext.save()
        }
    }

    public func deleteAllWishlist() {
        if let records = try? modelContext.fetch(FetchDescriptor<WishlistRecord>()) {
            records.forEach { modelContext.delete($0) }
            try? modelContext.save()
        }
    }

    public func fetchDiscoveredSpeciesKeys() -> Set<String> {
        guard let records = try? modelContext.fetch(FetchDescriptor<DiscoveredSpeciesRecord>()) else { return [] }
        return Set(records.map(\.normalizedSpeciesKey))
    }

    public func markSpeciesDiscovered(_ scientificName: String) throws {
        let key = Self.normalizedKey(scientificName)
        guard !key.isEmpty else { return }
        let existing = try modelContext.fetch(FetchDescriptor<DiscoveredSpeciesRecord>())
        guard !existing.contains(where: { $0.normalizedSpeciesKey == key }) else { return }
        modelContext.insert(DiscoveredSpeciesRecord(normalizedSpeciesKey: key))
        try modelContext.save()
    }

    public func clearDiscoveredSpecies() {
        if let records = try? modelContext.fetch(FetchDescriptor<DiscoveredSpeciesRecord>()) {
            records.forEach { modelContext.delete($0) }
            try? modelContext.save()
        }
    }

    public func fetchWateringHistory(forPlant plantID: UUID?) -> [WateringHistoryEvent] {
        let descriptor = FetchDescriptor<WateringHistoryRecord>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        guard let records = try? modelContext.fetch(descriptor) else { return [] }
        let events = records.compactMap { $0.toDomain() }
        if let plantID {
            return events.filter { $0.plantID == plantID }
        }
        return events
    }

    public func recordWateringEvent(_ event: WateringHistoryEvent) throws {
        modelContext.insert(WateringHistoryRecord(from: event))
        try modelContext.save()
    }

    public func updateWateringEvent(_ event: WateringHistoryEvent) throws {
        let descriptor = FetchDescriptor<WateringHistoryRecord>()
        if let record = try modelContext.fetch(descriptor).first(where: { $0.id == event.id }) {
            record.date = event.date
            record.kindRaw = event.kind.rawValue
            record.amountMilliliters = event.amountMilliliters
            record.intervalDaysUsed = event.intervalDaysUsed
        } else {
            modelContext.insert(WateringHistoryRecord(from: event))
        }
        try modelContext.save()
    }

    public func deleteWateringEvent(id: UUID) {
        let descriptor = FetchDescriptor<WateringHistoryRecord>()
        if let record = try? modelContext.fetch(descriptor).first(where: { $0.id == id }) {
            modelContext.delete(record)
            try? modelContext.save()
        }
    }

    private static func normalizeMovedPlantRecord(_ record: PlantRecord, destination: Room) {
        let currentExposure = record.lightExposureRaw.flatMap(PlantLightExposure.init(rawValue:)) ?? .nearWindow
        if (destination.placement == .outdoor) != currentExposure.isOutdoor {
            record.lightExposureRaw = PlantLightExposure.defaultValue(for: destination.placement).rawValue
        }
        let currentClimate = record.climateExposureRaw.flatMap(ClimateExposure.init(rawValue:)) ?? .away
        if !ClimateExposure.availableOptions(for: destination).contains(currentClimate) {
            record.climateExposureRaw = ClimateExposure.away.rawValue
        }
    }

    private static func normalizedKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }
}

/// Envuelve `SwiftDataGardenRepository` para abrir `ModelContainer` fuera del hilo principal
/// en la primera llamada asíncrona, evitando bloquear el arranque en frío de la app.
public actor LazyPersistentGardenRepository: GardenRepository {
    private var resolved: (any GardenRepository)?

    public init() {}

    private func backend() -> any GardenRepository {
        if let resolved {
            return resolved
        }
        let created: any GardenRepository = (try? SwiftDataGardenRepository.makePersistent()) ?? InMemoryGardenRepository()
        resolved = created
        return created
    }

    public func fetchHouse() async -> House? { await backend().fetchHouse() }
    public func createHouse(_ house: House) async throws { try await backend().createHouse(house) }
    public func updateHouse(_ house: House) async throws { try await backend().updateHouse(house) }
    public func deleteHouse() async { await backend().deleteHouse() }

    public func fetchRooms() async -> [Room] { await backend().fetchRooms() }
    public func addRoom(_ room: Room) async throws { try await backend().addRoom(room) }
    public func updateRoom(_ room: Room) async throws { try await backend().updateRoom(room) }
    public func deleteRoom(id: UUID, strategy: RoomDeletionStrategy) async throws { try await backend().deleteRoom(id: id, strategy: strategy) }

    public func fetchPlants(inRoom roomID: UUID?) async -> [Plant] { await backend().fetchPlants(inRoom: roomID) }
    public func addPlant(_ plant: Plant) async throws { try await backend().addPlant(plant) }
    public func updatePlant(_ plant: Plant) async throws { try await backend().updatePlant(plant) }
    public func movePlant(id: UUID, toRoom destinationRoomID: UUID) async throws { try await backend().movePlant(id: id, toRoom: destinationRoomID) }
    public func deletePlant(id: UUID) async { await backend().deletePlant(id: id) }

    public func fetchDiagnoses(forPlant plantID: UUID?) async -> [DiagnosisRecord] { await backend().fetchDiagnoses(forPlant: plantID) }
    public func saveDiagnosis(_ record: DiagnosisRecord) async throws { try await backend().saveDiagnosis(record) }
    public func updateDiagnosis(_ record: DiagnosisRecord) async throws { try await backend().updateDiagnosis(record) }

    public func fetchCareGuide(forScientificName scientificName: String) async -> CareGuide? { await backend().fetchCareGuide(forScientificName: scientificName) }
    public func saveCareGuide(_ guide: CareGuide) async throws { try await backend().saveCareGuide(guide) }

    public func fetchWishlist() async -> [WishlistItem] { await backend().fetchWishlist() }
    public func saveWishlistItem(_ item: WishlistItem) async throws { try await backend().saveWishlistItem(item) }
    public func deleteWishlistItem(id: UUID) async { await backend().deleteWishlistItem(id: id) }
    public func deleteAllWishlist() async { await backend().deleteAllWishlist() }

    public func fetchDiscoveredSpeciesKeys() async -> Set<String> { await backend().fetchDiscoveredSpeciesKeys() }
    public func markSpeciesDiscovered(_ scientificName: String) async throws { try await backend().markSpeciesDiscovered(scientificName) }
    public func clearDiscoveredSpecies() async { await backend().clearDiscoveredSpecies() }

    public func fetchWateringHistory(forPlant plantID: UUID?) async -> [WateringHistoryEvent] {
        await backend().fetchWateringHistory(forPlant: plantID)
    }
    public func recordWateringEvent(_ event: WateringHistoryEvent) async throws {
        try await backend().recordWateringEvent(event)
    }
    public func updateWateringEvent(_ event: WateringHistoryEvent) async throws {
        try await backend().updateWateringEvent(event)
    }
    public func deleteWateringEvent(id: UUID) async {
        await backend().deleteWateringEvent(id: id)
    }
}
#endif
