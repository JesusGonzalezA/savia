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
    public private(set) var wishlist: [WishlistItem] = []
    public private(set) var discoveredSpeciesKeys: Set<String> = []
    public private(set) var diagnoses: [DiagnosisRecord] = []
    public private(set) var dueFollowUps: [DiagnosisRecord] = []
    public private(set) var wateringHistoryByPlant: [UUID: [WateringHistoryEvent]] = [:]
    public private(set) var plantNetSuffix: String?
    public private(set) var geminiSuffix: String?

    public private(set) var weather: DailyWeatherSummary?
    public private(set) var todayPlan: TodayWateringPlan = .empty
    public private(set) var careRecommendations: [CareRecommendation] = []
    public private(set) var environmentAdvice: [EnvironmentAdvice] = []
    public private(set) var relocationAdvice: [EnvironmentAdvice] = []
    public private(set) var dismissedAdviceKeys: Set<String> = []
    public private(set) var reminderSettings: DailyReminderSettings = DailyReminderSettings()
    public private(set) var notificationPermissionDenied = false
    public private(set) var hasLoadedInitialData = false

    public let isUITestMode: Bool
    private let forceDueFollowUp: Bool

    private let repository: any GardenRepository
    private let geocoder: any LocationGeocoder
    private let currentLocationProvider: any CurrentLocationProvider
    private let headingProvider: any HeadingProvider
    private let secretStore: any SecretStore
    private let aiKeyValidator: any AIKeyValidator
    private let plantIdentifier: any PlantIdentifier
    private let careGuideProvider: any CareGuideProvider
    private let plantDoctor: any PlantDoctor
    private let weatherProvider: any WeatherProvider
    private let notificationScheduler: any NotificationScheduler
    private let photoStripper: any PhotoMetadataStripper
    private var careGuideCache: [String: CareGuide] = [:]

    public init(
        repository: any GardenRepository,
        geocoder: any LocationGeocoder,
        currentLocationProvider: any CurrentLocationProvider,
        headingProvider: any HeadingProvider = FakeHeadingProvider(),
        secretStore: any SecretStore,
        aiKeyValidator: any AIKeyValidator = FakeAIKeyValidator(),
        plantIdentifier: any PlantIdentifier,
        careGuideProvider: any CareGuideProvider,
        plantDoctor: any PlantDoctor,
        weatherProvider: any WeatherProvider,
        notificationScheduler: any NotificationScheduler,
        photoStripper: any PhotoMetadataStripper = JPEGMetadataStripper(),
        isUITestMode: Bool = false,
        forceDueFollowUp: Bool = false
    ) {
        self.repository = repository
        self.geocoder = geocoder
        self.currentLocationProvider = currentLocationProvider
        self.headingProvider = headingProvider
        self.secretStore = secretStore
        self.aiKeyValidator = aiKeyValidator
        self.plantIdentifier = plantIdentifier
        self.careGuideProvider = careGuideProvider
        self.plantDoctor = plantDoctor
        self.weatherProvider = weatherProvider
        self.notificationScheduler = notificationScheduler
        self.photoStripper = photoStripper
        self.isUITestMode = isUITestMode
        self.forceDueFollowUp = forceDueFollowUp
    }

    public func load() async {
        // 1. Carga paralela de datos críticos para pintar "Hoy" al instante
        async let fetchedHouse = repository.fetchHouse()
        async let fetchedRooms = repository.fetchRooms()
        async let fetchedPlants = repository.fetchPlants(inRoom: nil)
        async let fetchedDiagnoses = repository.fetchDiagnoses(forPlant: nil)
        async let fetchedHistory = repository.fetchWateringHistory(forPlant: nil)

        house = await fetchedHouse
        rooms = await fetchedRooms
        plants = await fetchedPlants
        diagnoses = await fetchedDiagnoses
        let allHistory = await fetchedHistory
        wateringHistoryByPlant = Dictionary(grouping: allHistory, by: \.plantID)
        dueFollowUps = DiagnosisAdvisor.dueFollowUps(diagnoses: diagnoses, now: .now)
        dismissedAdviceKeys = loadDismissedAdviceKeys(for: .now)
        hasLoadedInitialData = true

        if isUITestMode {
            async let fetchedWishlist = repository.fetchWishlist()
            async let fetchedDiscovered = repository.fetchDiscoveredSpeciesKeys()
            async let fetchedPlantNet = secretStore.maskedSuffix(for: .plantNet)
            async let fetchedGemini = secretStore.maskedSuffix(for: .gemini)
            async let fetchedReminders = notificationScheduler.loadSettings()

            wishlist = await fetchedWishlist
            discoveredSpeciesKeys = await fetchedDiscovered
            plantNetSuffix = await fetchedPlantNet
            geminiSuffix = await fetchedGemini
            reminderSettings = await fetchedReminders
            await refreshTodayPlan()
            return
        }

        // 2. Plan inmediato con el último clima persistido (0 ms de espera de red)
        if let house {
            let instantWeather = weather
                ?? OpenMeteoWeatherProvider.lastPersistedSummary(for: house.location)
                ?? DailyWeatherSummary(
                    temperatureCelsius: 14,
                    expectedRainMillimetersTomorrow: 0,
                    evapotranspirationMillimeters: 2.5
                )
            weather = instantWeather
            recomputePlan(for: house, weather: instantWeather, now: .now)
        } else {
            clearPlanState()
        }

        // 3. Datos secundarios y actualización meteorológica en segundo plano sin bloquear el arranque
        Task { @MainActor in
            async let fetchedWishlist = repository.fetchWishlist()
            async let fetchedDiscovered = repository.fetchDiscoveredSpeciesKeys()
            async let fetchedPlantNet = secretStore.maskedSuffix(for: .plantNet)
            async let fetchedGemini = secretStore.maskedSuffix(for: .gemini)
            async let fetchedReminders = notificationScheduler.loadSettings()

            wishlist = await fetchedWishlist
            discoveredSpeciesKeys = await fetchedDiscovered
            plantNetSuffix = await fetchedPlantNet
            geminiSuffix = await fetchedGemini
            reminderSettings = await fetchedReminders
        }

        Task { @MainActor in
            await refreshTodayPlan()
        }
    }

    public func refreshTodayPlan(now: Date = .now) async {
        dueFollowUps = DiagnosisAdvisor.dueFollowUps(diagnoses: diagnoses, now: now)
        guard let house else {
            clearPlanState()
            await notificationScheduler.syncPendingCount(0)
            return
        }

        let resolvedWeather: DailyWeatherSummary
        do {
            resolvedWeather = try await weatherProvider.forecast(for: house.location)
        } catch {
            resolvedWeather = weather
                ?? OpenMeteoWeatherProvider.lastPersistedSummary(for: house.location)
                ?? DailyWeatherSummary(
                    temperatureCelsius: 14,
                    expectedRainMillimetersTomorrow: 0,
                    evapotranspirationMillimeters: 2.5
                )
        }
        weather = resolvedWeather
        _ = recomputePlan(for: house, weather: resolvedWeather, now: now)
        await syncUpcomingNotifications(now: now)
    }

    private func syncUpcomingNotifications(now: Date = .now) async {
        guard house != nil else {
            await notificationScheduler.syncUpcomingSchedule([])
            return
        }
        let schedule = wateringSchedule(days: 14, now: now)
        let days = schedule
            .map { ScheduledNotificationDay(date: $0.key, count: $0.value.count) }
            .sorted { $0.date < $1.date }
        await notificationScheduler.syncUpcomingSchedule(days)
    }

    private func clearPlanState() {
        weather = nil
        todayPlan = .empty
        careRecommendations = []
        environmentAdvice = []
        relocationAdvice = []
    }

    @discardableResult
    private func recomputePlan(
        for house: House,
        weather resolvedWeather: DailyWeatherSummary,
        now: Date
    ) -> Int {
        let calendar = Calendar(identifier: .gregorian)
        let currentMonth = calendar.component(.month, from: now)
        let latitude = house.location.latitude

        let plan = WateringEngine.planForToday(
            plants: plants,
            rooms: rooms,
            weather: resolvedWeather,
            now: now,
            latitude: latitude,
            wateringHistoryByPlant: wateringHistoryByPlant,
            calendar: calendar
        )
        todayPlan = plan
        careRecommendations = CareScheduler.dueRecommendations(
            plants: plants,
            rooms: rooms,
            now: now,
            latitude: latitude,
            calendar: calendar
        )

        let needsByPlantID = Dictionary(
            uniqueKeysWithValues: plants.map { ($0.id, SpeciesEnvironmentNeeds.forSpecies($0.species.scientificName)) }
        )
        environmentAdvice = EnvironmentAdvisor.dailyAdvice(
            rooms: rooms,
            plants: plants,
            needsByPlantID: needsByPlantID,
            forecast: EnvironmentForecast(
                minTemperatureCelsius: resolvedWeather.minTemperatureCelsius,
                maxTemperatureCelsius: resolvedWeather.maxTemperatureCelsius
            )
        )
        relocationAdvice = EnvironmentAdvisor.relocationAdvice(
            rooms: rooms,
            plants: plants,
            needsByPlantID: needsByPlantID,
            latitude: latitude,
            month: currentMonth
        )
        return plan.dueToday.count
    }

    public func currentAtmosphere(now: Date = .now) -> GardenAtmosphere {
        let latitude = house?.location.latitude ?? 40.42
        return GardenAtmosphere.current(date: now, latitude: latitude)
    }

    public func wateredTodayCount(now: Date = .now) -> Int {
        let calendar = Calendar.current
        return plants.filter { plant in
            guard let last = plant.lastWateredAt else { return false }
            return calendar.isDate(last, inSameDayAs: now)
        }.count
    }

    public func requestCurrentApproximateLocation() async throws -> ApproximateLocation {
        try await currentLocationProvider.requestApproximateLocation()
    }

    public func measureCompassHeading() async throws -> Double {
        try await headingProvider.currentHeadingDegrees()
    }

    public func baselineLight(for room: Room, now: Date = .now) -> LightLevel {
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        let latitude = house?.location.latitude ?? 40.42
        return LightCalculator.roomBaselineLight(room: room, allRooms: rooms, latitude: latitude, month: month)
    }

    public func effectiveLight(
        for plant: Plant,
        in room: Room,
        now: Date = .now
    ) -> LightLevel {
        let latitude = house?.location.latitude ?? 40.42
        return LightCalculator.effectiveLightLevel(
            latitude: latitude,
            date: now,
            room: room,
            allRooms: rooms,
            plant: plant
        )
    }

    public func effectiveLightPreview(
        room: Room,
        exposure: PlantLightExposure,
        calibration: LightCalibration,
        now: Date = .now
    ) -> LightLevel {
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        let latitude = house?.location.latitude ?? 40.42
        let awningDeployed = LightCalculator.isShadedByDeployedAwning(room: room, allRooms: rooms)
        return LightCalculator.effectiveLightLevel(
            latitude: latitude,
            month: month,
            room: room,
            plantExposure: exposure,
            calibration: calibration,
            awningDeployed: awningDeployed
        )
    }

    public func wateringRecommendation(
        for plant: Plant,
        in room: Room,
        now: Date = .now
    ) -> WateringRecommendation {
        let currentWeather = weather ?? DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.5
        )
        let latitude = house?.location.latitude ?? 40.42
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        let season = LightCalculator.season(forMonth: month, latitude: latitude)
        let effectiveLight = effectiveLight(for: plant, in: room, now: now)
        return WateringEngine.calculate(
            profile: WateringProfile.forSpecies(plant.species.scientificName),
            room: room,
            plant: plant,
            effectiveLight: effectiveLight,
            season: season,
            weather: currentWeather,
            adaptiveAdjustment: adaptiveAdjustment(for: plant.id)
        )
    }

    public func wateringHistory(for plantID: UUID) -> [WateringHistoryEvent] {
        (wateringHistoryByPlant[plantID] ?? []).sorted { $0.date > $1.date }
    }

    public func adaptiveAdjustment(for plantID: UUID) -> AdaptiveWateringAdjustment {
        AdaptiveWateringLearner.estimate(from: wateringHistoryByPlant[plantID] ?? [])
    }

    public func careStatus(
        for plant: Plant,
        in room: Room,
        now: Date = .now
    ) -> PlantCareStatus {
        let latitude = house?.location.latitude ?? 40.42
        return CareScheduler.status(for: plant, in: room, now: now, latitude: latitude)
    }

    public func relocationAdvice(for plantID: UUID) -> EnvironmentAdvice? {
        relocationAdvice.first { $0.plantID == plantID }
    }

    public func speciesHabitat(for scientificName: String) -> SpeciesHabitat {
        SpeciesEnvironmentNeeds.forSpecies(scientificName).habitat
    }

    public func roomFits(for scientificName: String, now: Date = .now) -> [RoomFitEvaluation] {
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        let latitude = house?.location.latitude ?? 40.42
        return EnvironmentAdvisor.evaluateRoomFit(
            for: scientificName,
            in: rooms,
            latitude: latitude,
            month: month
        )
    }

    public func ownsSpecies(scientificName: String) -> Bool {
        let key = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return plants.contains {
            $0.species.scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current) == key
        }
    }

    public func wishlistItem(forScientificName scientificName: String) -> WishlistItem? {
        let key = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        return wishlist.first {
            $0.species.scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
                .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current) == key
        }
    }

    public func isInWishlist(scientificName: String) -> Bool {
        wishlistItem(forScientificName: scientificName) != nil
    }

    public func toggleWishlist(species: Species, photoData: Data? = nil, note: String? = nil) async throws {
        if let existing = wishlistItem(forScientificName: species.scientificName) {
            await repository.deleteWishlistItem(id: existing.id)
        } else {
            let cleanPhoto = photoData.flatMap { try? photoStripper.stripMetadata(from: $0).data }
            let item = WishlistItem(species: species, photoData: cleanPhoto ?? photoData, note: note)
            try await repository.saveWishlistItem(item)
            try? await repository.markSpeciesDiscovered(species.scientificName)
            discoveredSpeciesKeys = await repository.fetchDiscoveredSpeciesKeys()
        }
        wishlist = await repository.fetchWishlist()
    }

    public func removeFromWishlist(id: UUID) async {
        await repository.deleteWishlistItem(id: id)
        wishlist = await repository.fetchWishlist()
    }

    public func isSpeciesDiscovered(_ scientificName: String) -> Bool {
        let key = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        if discoveredSpeciesKeys.contains(key) { return true }
        if ownsSpecies(scientificName: scientificName) { return true }
        if isInWishlist(scientificName: scientificName) { return true }
        return false
    }

    public func discoveredCatalogCount() -> Int {
        LocalPlantCatalog.allEntries.filter { isSpeciesDiscovered($0.species.scientificName) }.count
    }

    public func markSpeciesDiscovered(_ scientificName: String) async {
        try? await repository.markSpeciesDiscovered(scientificName)
        discoveredSpeciesKeys = await repository.fetchDiscoveredSpeciesKeys()
    }

    public func hydrationLevel(for plant: Plant, now: Date = .now) -> Double {
        let room = self.room(for: plant.roomID)
        let rec = room.map { wateringRecommendation(for: plant, in: $0, now: now) }
        let interval = plant.customWateringIntervalDays ?? rec?.intervalDays ?? WateringProfile.forSpecies(plant.species.scientificName).baseIntervalDays
        return WateringEngine.hydrationLevel(for: plant, intervalDays: interval, now: now)
    }

    public func averageGardenHydrationPercent(now: Date = .now) -> Int {
        guard !plants.isEmpty else { return 100 }
        let sum = plants.reduce(0.0) { $0 + hydrationLevel(for: $1, now: now) }
        return Int(((sum / Double(plants.count)) * 100.0).rounded())
    }

    public func relocationWarning(for plant: Plant, movingTo room: Room, now: Date = .now) -> EnvironmentAdvice? {
        let month = Calendar(identifier: .gregorian).component(.month, from: now)
        let latitude = house?.location.latitude ?? 40.42
        return EnvironmentAdvisor.relocationWarning(for: plant, movingTo: room, latitude: latitude, month: month)
    }

    public func exportBackupJSON() throws -> String {
        let data = try GardenBackupExporter.encodeJSON(
            house: house,
            rooms: rooms,
            plants: plants,
            diagnoses: diagnoses,
            wishlist: wishlist,
            discoveredSpecies: Array(discoveredSpeciesKeys)
        )
        return String(decoding: data, as: UTF8.self)
    }

    public func deleteAllData(includeSecrets: Bool = false) async {
        await repository.deleteHouse()
        await repository.deleteAllWishlist()
        await repository.clearDiscoveredSpecies()
        careGuideCache.removeAll()
        if includeSecrets {
            for key in SecretKey.allCases {
                await secretStore.delete(for: key)
            }
        }
        await load()
    }

    public func diagnoses(for plantID: UUID) -> [DiagnosisRecord] {
        diagnoses.filter { $0.plantID == plantID }
    }

    public func plant(for id: UUID) -> Plant? {
        plants.first { $0.id == id }
    }

    public func displayName(forPlantID id: UUID) -> String {
        guard let plant = plant(for: id) else { return "Planta" }
        return displayNamesByPlantID()[id] ?? plant.baseDisplayName
    }

    public func diagnose(
        plant: Plant,
        symptoms: [PlantSymptom],
        note: String?,
        rawPhotos: [Data]
    ) async throws -> (DiagnosisResult, Data?) {
        let sanitizedPhotos = try rawPhotos.map { try photoStripper.stripMetadata(from: $0) }
        let request = try DiagnosisRequest(
            speciesScientificName: plant.species.scientificName,
            symptoms: symptoms,
            note: note,
            photos: sanitizedPhotos
        )
        let result = try await plantDoctor.diagnose(request)
        return (result, sanitizedPhotos.first?.data)
    }

    public func saveDiagnosis(
        plantID: UUID,
        symptoms: [PlantSymptom],
        note: String?,
        initialPhotoData: Data?,
        result: DiagnosisResult,
        applyWateringAdjustment: Bool,
        followUpDays: Int,
        now: Date = .now
    ) async throws {
        let calendar = Calendar(identifier: .gregorian)
        let followUpDate = forceDueFollowUp
            ? now
            : (calendar.date(byAdding: .day, value: followUpDays, to: now) ?? now)

        let record = DiagnosisRecord(
            plantID: plantID,
            createdAt: now,
            symptoms: symptoms,
            note: note,
            initialPhotoData: initialPhotoData,
            result: result,
            appliedWateringAdjustment: applyWateringAdjustment && result.suggestedIntervalDays != nil,
            followUpDate: followUpDate,
            controlPhotoData: nil,
            isResolved: false
        )
        try await repository.saveDiagnosis(record)

        if applyWateringAdjustment,
           let suggestedDays = result.suggestedIntervalDays,
           var plant = plants.first(where: { $0.id == plantID }) {
            plant.customWateringIntervalDays = suggestedDays
            plant.nextWateringDate = WateringEngine.nextWateringDate(from: now, intervalDays: suggestedDays)
            try await repository.updatePlant(plant)
        }

        await load()
    }

    public func resolveFollowUp(diagnosisID: UUID, controlPhotoData: Data?) async throws {
        guard var record = diagnoses.first(where: { $0.id == diagnosisID }) else {
            throw DiagnosisValidationError.diagnosisNotFound
        }
        if let controlPhotoData {
            record.controlPhotoData = try? photoStripper.stripMetadata(from: controlPhotoData).data
        }
        record.isResolved = true
        try await repository.updateDiagnosis(record)
        await load()
    }

    public func rescheduleFollowUp(
        diagnosisID: UUID,
        days: Int,
        controlPhotoData: Data?,
        now: Date = .now
    ) async throws {
        guard var record = diagnoses.first(where: { $0.id == diagnosisID }) else {
            throw DiagnosisValidationError.diagnosisNotFound
        }
        if let controlPhotoData {
            record.controlPhotoData = try? photoStripper.stripMetadata(from: controlPhotoData).data
        }
        let calendar = Calendar(identifier: .gregorian)
        record.followUpDate = calendar.date(byAdding: .day, value: max(1, days), to: now) ?? now
        try await repository.updateDiagnosis(record)
        await load()
    }

    public func markWatered(plantID: UUID, now: Date = .now) async throws {
        guard var plant = plants.first(where: { $0.id == plantID }),
              let room = room(for: plant.roomID) else {
            throw PlantValidationError.plantNotFound
        }
        let rec = wateringRecommendation(for: plant, in: room, now: now)
        let interval = plant.customWateringIntervalDays ?? rec.intervalDays
        plant.lastWateredAt = now
        plant.nextWateringDate = WateringEngine.nextWateringDate(from: now, intervalDays: interval)
        try await repository.updatePlant(plant)
        try? await repository.recordWateringEvent(
            WateringHistoryEvent(
                plantID: plant.id,
                date: now,
                kind: .watered,
                amountMilliliters: rec.amountMilliliters,
                intervalDaysUsed: interval
            )
        )
        await load()
    }

    public func markAllDueTodayWatered(now: Date = .now) async throws {
        let ids = todayPlan.dueToday.map(\.plantID)
        guard !ids.isEmpty else { return }
        for plantID in ids {
            guard var plant = plants.first(where: { $0.id == plantID }),
                  let room = room(for: plant.roomID) else { continue }
            let rec = wateringRecommendation(for: plant, in: room, now: now)
            let interval = plant.customWateringIntervalDays ?? rec.intervalDays
            plant.lastWateredAt = now
            plant.nextWateringDate = WateringEngine.nextWateringDate(from: now, intervalDays: interval)
            try await repository.updatePlant(plant)
            try? await repository.recordWateringEvent(
                WateringHistoryEvent(
                    plantID: plant.id,
                    date: now,
                    kind: .watered,
                    amountMilliliters: rec.amountMilliliters,
                    intervalDaysUsed: interval
                )
            )
        }
        await load()
    }

    public func deferWateringForMoisture(
        plantID: UUID,
        moisture: SubstrateMoistureCheck,
        now: Date = .now
    ) async throws {
        if moisture == .dry {
            try await markWatered(plantID: plantID, now: now)
            return
        }
        guard var plant = plants.first(where: { $0.id == plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        plant.nextWateringDate = WateringEngine.postponedDate(for: moisture, from: now)
        try await repository.updatePlant(plant)
        let kind: WateringEventKind = moisture == .wet ? .substrateWet : .substrateSlightlyMoist
        try? await repository.recordWateringEvent(
            WateringHistoryEvent(plantID: plant.id, date: now, kind: kind)
        )
        await load()
    }

    /// Revisa el sustrato de todas las plantas pendientes hoy de una sola vez ("Revisar todas").
    public func deferAllDueTodayForMoisture(
        _ moisture: SubstrateMoistureCheck,
        now: Date = .now
    ) async throws {
        if moisture == .dry {
            try await markAllDueTodayWatered(now: now)
            return
        }
        let ids = todayPlan.dueToday.map(\.plantID)
        guard !ids.isEmpty else { return }
        let kind: WateringEventKind = moisture == .wet ? .substrateWet : .substrateSlightlyMoist
        let postponedDate = WateringEngine.postponedDate(for: moisture, from: now)
        for plantID in ids {
            guard var plant = plants.first(where: { $0.id == plantID }) else { continue }
            plant.nextWateringDate = postponedDate
            try await repository.updatePlant(plant)
            try? await repository.recordWateringEvent(
                WateringHistoryEvent(plantID: plant.id, date: now, kind: kind)
            )
        }
        await load()
    }

    /// Registra feedback explícito del usuario ("Más riego" / "Perfecto" / "Menos riego")
    /// y recalcula el próximo riego con el nuevo ajuste bayesiano.
    public func recordWateringFeedback(
        plantID: UUID,
        feedback: WateringFeedback,
        now: Date = .now
    ) async throws {
        guard var plant = plants.first(where: { $0.id == plantID }),
              let room = room(for: plant.roomID) else {
            throw PlantValidationError.plantNotFound
        }
        let event = WateringHistoryEvent(plantID: plant.id, date: now, kind: feedback.eventKind)
        try await repository.recordWateringEvent(event)
        var updatedHistory = wateringHistoryByPlant[plant.id] ?? []
        updatedHistory.insert(event, at: 0)
        wateringHistoryByPlant[plant.id] = updatedHistory

        if let lastWatered = plant.lastWateredAt {
            let rec = wateringRecommendation(for: plant, in: room, now: now)
            let interval = plant.customWateringIntervalDays ?? rec.intervalDays
            plant.nextWateringDate = WateringEngine.nextWateringDate(from: lastWatered, intervalDays: interval)
            try await repository.updatePlant(plant)
        }
        await load()
    }

    /// Añade un evento manual al histórico de riego (por ejemplo, un riego pasado con su fecha real).
    public func addManualWateringEvent(
        plantID: UUID,
        date: Date,
        kind: WateringEventKind,
        amountMilliliters: Int?,
        now: Date = .now
    ) async throws {
        guard let plant = plants.first(where: { $0.id == plantID }),
              let room = room(for: plant.roomID) else {
            throw PlantValidationError.plantNotFound
        }
        let rec = wateringRecommendation(for: plant, in: room, now: now)
        let interval = plant.customWateringIntervalDays ?? rec.intervalDays
        let event = WateringHistoryEvent(
            plantID: plantID,
            date: date,
            kind: kind,
            amountMilliliters: kind == .watered ? (amountMilliliters ?? rec.amountMilliliters) : nil,
            intervalDaysUsed: kind == .watered ? interval : nil
        )
        try await repository.recordWateringEvent(event)
        try await reconcilePlantScheduleFromHistory(plantID: plantID, now: now)
    }

    /// Edita un evento del histórico de riego (fecha, tipo o mililitros) y recalcula la planta.
    public func updateWateringEvent(
        _ event: WateringHistoryEvent,
        now: Date = .now
    ) async throws {
        try await repository.updateWateringEvent(event)
        try await reconcilePlantScheduleFromHistory(plantID: event.plantID, now: now)
    }

    /// Borra un evento erróneo del histórico y recalcula `lastWateredAt` y `nextWateringDate`.
    public func deleteWateringEvent(
        id: UUID,
        plantID: UUID,
        now: Date = .now
    ) async throws {
        await repository.deleteWateringEvent(id: id)
        try await reconcilePlantScheduleFromHistory(plantID: plantID, now: now)
    }

    /// Deshace el último riego registrado (incluidos riegos previos a la existencia del histórico).
    public func undoLastWatering(plantID: UUID, now: Date = .now) async throws {
        let history = await repository.fetchWateringHistory(forPlant: plantID)
        if let latestWatered = history.first(where: { $0.kind == .watered }) {
            await repository.deleteWateringEvent(id: latestWatered.id)
            try await reconcilePlantScheduleFromHistory(plantID: plantID, now: now)
            return
        }
        guard var plant = plants.first(where: { $0.id == plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        plant.lastWateredAt = nil
        plant.nextWateringDate = nil
        try await repository.updatePlant(plant)
        await load()
    }

    private func reconcilePlantScheduleFromHistory(plantID: UUID, now: Date) async throws {
        guard var plant = plants.first(where: { $0.id == plantID }),
              let room = room(for: plant.roomID) else {
            await load()
            return
        }
        let history = await repository.fetchWateringHistory(forPlant: plantID)
            .sorted { $0.date > $1.date }
        wateringHistoryByPlant[plantID] = history

        if let latestWatered = history.first(where: { $0.kind == .watered }) {
            plant.lastWateredAt = latestWatered.date
            let rec = wateringRecommendation(for: plant, in: room, now: now)
            let interval = plant.customWateringIntervalDays ?? rec.intervalDays
            plant.nextWateringDate = WateringEngine.nextWateringDate(from: latestWatered.date, intervalDays: interval)
        } else {
            plant.lastWateredAt = nil
            plant.nextWateringDate = nil
        }

        try await repository.updatePlant(plant)
        await load()
    }

    public func markAllCareRecommendationsDone(now: Date = .now) async throws {
        let pending = careRecommendations
        guard !pending.isEmpty else { return }
        for rec in pending {
            guard var plant = plants.first(where: { $0.id == rec.plantID }) else { continue }
            switch rec.kind {
            case .fertilize:
                plant.lastFertilizedAt = now
            case .pestPrevention:
                plant.lastPreventiveTreatmentAt = now
            }
            try await repository.updatePlant(plant)
        }
        await load()
    }

    public func markFertilized(plantID: UUID, now: Date = .now) async throws {
        guard var plant = plants.first(where: { $0.id == plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        plant.lastFertilizedAt = now
        try await repository.updatePlant(plant)
        await load()
    }

    public func markPreventiveTreatmentDone(plantID: UUID, now: Date = .now) async throws {
        guard var plant = plants.first(where: { $0.id == plantID }) else {
            throw PlantValidationError.plantNotFound
        }
        plant.lastPreventiveTreatmentAt = now
        try await repository.updatePlant(plant)
        await load()
    }

    public func toggleAwning(roomID: UUID) async throws {
        guard var target = rooms.first(where: { $0.id == roomID }), target.hasRetractableAwning else {
            return
        }
        target.isAwningDeployed.toggle()
        try await repository.updateRoom(target)
        await load()
    }

    /// Marca un consejo (o grupo de consejos) como hecho durante el día de hoy.
    public func dismissAdviceGroup(key: String, now: Date = .now) {
        dismissedAdviceKeys.insert(key)
        if !isUITestMode {
            let storageKey = Self.dismissedAdviceStorageKey(for: now)
            UserDefaults.standard.set(Array(dismissedAdviceKeys), forKey: storageKey)
        }
    }

    public func isAdviceGroupDismissed(key: String) -> Bool {
        dismissedAdviceKeys.contains(key)
    }

    /// Mueve varias plantas de golpe a una estancia sugerida desde un consejo agrupado.
    public func movePlants(ids: [UUID], toRoom destinationRoomID: UUID) async throws {
        for id in ids {
            try await repository.movePlant(id: id, toRoom: destinationRoomID)
        }
        await load()
    }

    private func loadDismissedAdviceKeys(for date: Date) -> Set<String> {
        guard !isUITestMode else { return dismissedAdviceKeys }
        let storageKey = Self.dismissedAdviceStorageKey(for: date)
        let saved = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
        return Set(saved)
    }

    private static func dismissedAdviceStorageKey(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "dev.savia.dismissedAdvice.\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
    }

    public func updateReminder(isEnabled: Bool, hour: Int, minute: Int) async {
        let desired = DailyReminderSettings(isEnabled: isEnabled, hour: hour, minute: minute)
        let status = await notificationScheduler.updateSettings(
            desired,
            pendingTodayCount: todayPlan.dueToday.count
        )
        reminderSettings = await notificationScheduler.loadSettings()
        notificationPermissionDenied = (status == .denied)
        if status == .authorized && reminderSettings.isEnabled {
            await syncUpcomingNotifications()
        }
    }

    public func plantCount(in roomID: UUID) -> Int {
        plants.filter { $0.roomID == roomID }.count
    }

    public func room(for id: UUID) -> Room? {
        rooms.first { $0.id == id }
    }

    public func displayNamesByPlantID() -> [UUID: String] {
        PlantCatalog.displayNames(for: plants)
    }

    public func plantsGroupedByRoom(query: String, roomFilterID: UUID?) -> [(Room, [Plant])] {
        let names = displayNamesByPlantID()
        let filtered = PlantCatalog.search(plants, query: query)
        let targetRooms = roomFilterID.flatMap { id in rooms.filter { $0.id == id } } ?? rooms

        return targetRooms.map { room in
            let roomPlants = filtered
                .filter { $0.roomID == room.id }
                .sorted { lhs, rhs in
                    let leftName = names[lhs.id] ?? lhs.baseDisplayName
                    let rightName = names[rhs.id] ?? rhs.baseDisplayName
                    return leftName.localizedCaseInsensitiveCompare(rightName) == .orderedAscending
                }
            return (room, roomPlants)
        }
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

    public func addPlant(
        species: Species,
        nickname: String?,
        roomID: UUID,
        photoData: Data?,
        lightExposure: PlantLightExposure? = nil,
        lightCalibration: LightCalibration = .auto,
        climateExposure: ClimateExposure = .away,
        size: PlantSize = .medium,
        hasDrainageSaucer: Bool = false
    ) async throws {
        let targetRoom = room(for: roomID)
        let resolvedExposure = lightExposure ?? PlantLightExposure.defaultValue(for: targetRoom?.placement ?? .indoor)
        let resolvedClimate: ClimateExposure = {
            guard let targetRoom, ClimateExposure.availableOptions(for: targetRoom).contains(climateExposure) else {
                return .away
            }
            return climateExposure
        }()
        let plant = try Plant(
            species: species,
            nickname: nickname,
            roomID: roomID,
            photoData: photoData,
            lightExposure: resolvedExposure,
            lightCalibration: lightCalibration,
            climateExposure: resolvedClimate,
            size: size,
            hasDrainageSaucer: hasDrainageSaucer
        )
        try await repository.addPlant(plant)
        try? await repository.markSpeciesDiscovered(species.scientificName)
        await load()
    }

    public func updatePlant(_ plant: Plant) async throws {
        try await repository.updatePlant(plant)
        await load()
    }

    public func movePlant(id: UUID, toRoom destinationRoomID: UUID) async throws {
        try await repository.movePlant(id: id, toRoom: destinationRoomID)
        await load()
    }

    public func deletePlant(id: UUID) async {
        await repository.deletePlant(id: id)
        await load()
    }

    public func identifyPlant(rawJPEGData: Data) async throws -> IdentificationResult {
        let sanitized = try photoStripper.stripMetadata(from: rawJPEGData)
        let result = try await plantIdentifier.identify(photo: sanitized)
        if !result.isLowConfidence, let top = result.candidates.first {
            try? await repository.markSpeciesDiscovered(top.species.scientificName)
            discoveredSpeciesKeys = await repository.fetchDiscoveredSpeciesKeys()
        }
        return result
    }

    public func wateringSchedule(days: Int = 90, now: Date = .now) -> [Date: [ScheduledWateringEvent]] {
        let currentWeather = weather ?? DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.5
        )
        let latitude = house?.location.latitude ?? 40.42
        return WateringEngine.upcomingSchedule(
            plants: plants,
            rooms: rooms,
            weather: currentWeather,
            from: now,
            days: days,
            latitude: latitude,
            wateringHistoryByPlant: wateringHistoryByPlant
        )
    }

    /// Combina los riegos previstos futuros con los riegos pasados (y de hoy ya realizados)
    /// para mostrarlos juntos en el calendario mensual (@REQ-102).
    public func calendarWateringEvents(days: Int = 90, now: Date = .now) -> [Date: [ScheduledWateringEvent]] {
        var combined = wateringSchedule(days: days, now: now)
        let completed = WateringEngine.completedWateringHistoryByDay(
            plants: plants,
            rooms: rooms,
            wateringHistoryByPlant: wateringHistoryByPlant
        )
        for (day, events) in completed {
            combined[day, default: []].append(contentsOf: events)
        }
        for day in combined.keys {
            combined[day]?.sort { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted {
                    return !lhs.isCompleted
                }
                return lhs.plantDisplayName.localizedCaseInsensitiveCompare(rhs.plantDisplayName) == .orderedAscending
            }
        }
        return combined
    }

    public func careGuide(for scientificName: String) async throws -> CareGuide {
        let cleaned = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = cleaned.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        if let cached = careGuideCache[key] {
            return cached
        }
        // 1. Base de datos local de especies comunes (instantáneo y 0 llamadas IA).
        if let local = LocalPlantCatalog.careGuide(for: cleaned) {
            careGuideCache[key] = local
            return local
        }
        // 2. Caché persistente local (SwiftData).
        if let persisted = await repository.fetchCareGuide(forScientificName: cleaned) {
            careGuideCache[key] = persisted
            return persisted
        }
        // 3. Gemini solo para especies desconocidas, guardando el resultado en caché persistente.
        var guide = try await careGuideProvider.careGuide(forScientificName: cleaned)
        guide.source = .cachedAI
        try? await repository.saveCareGuide(guide)
        careGuideCache[key] = guide
        return guide
    }

    public func saveSecret(_ value: String, for key: SecretKey) async throws {
        let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw SecretStoreError.emptyValue
        }
        try await aiKeyValidator.validate(cleaned, for: key)
        try await secretStore.save(cleaned, for: key)
        await load()
    }

    public func validateSavedSecret(for key: SecretKey) async throws {
        guard let value = await secretStore.read(for: key), !value.isEmpty else {
            throw AIProviderError.missingAPIKey(key)
        }
        try await aiKeyValidator.validate(value, for: key)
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
        if let plantError = error as? PlantValidationError {
            return switch plantError {
            case .emptySpecies: "Indica la especie o identifícala con una foto"
            case .nicknameTooLong(let max): "El apodo puede tener como máximo \(max) caracteres"
            case .roomRequired: "Elige en qué estancia está la planta"
            case .roomNotFound: "La estancia seleccionada ya no existe"
            case .plantNotFound: "No encontramos esa planta"
            case .cannotMoveToSameRoom: "Elige una estancia diferente"
            }
        }
        if let diagError = error as? DiagnosisValidationError {
            return switch diagError {
            case .noSymptoms: "Elige al menos un síntoma para continuar"
            case .invalidPhotoCount: "Añade entre 1 y 3 fotos antes de analizar"
            case .invalidFollowUpDays: "Elige 3, 5 o 7 días para la revisión"
            case .diagnosisNotFound: "No encontramos ese diagnóstico"
            }
        }
        if let photoError = error as? PhotoPrivacyError {
            return switch photoError {
            case .emptyPhoto: "La foto está vacía. Prueba con otra imagen"
            case .unsupportedFormat: "Formato de imagen no válido. Usa una foto JPEG"
            }
        }
        if let aiError = error as? AIProviderError {
            return switch aiError {
            case .missingAPIKey(.plantNet):
                "Para identificar plantas configura tu clave de Pl@ntNet en Ajustes."
            case .missingAPIKey(.gemini):
                "Para usar el doctor o ver fichas de especies raras configura tu clave de Gemini en Ajustes."
            case .invalidAPIKey(let service, let detail):
                detail.map { "La clave de \(service.rawValue) no es válida (\($0)). Revísala en Ajustes." }
                    ?? "La clave de \(service.rawValue) no es válida. Revísala en Ajustes."
            case .quotaExceeded(let service):
                "\(service.rawValue) ha alcanzado su límite de uso por ahora. Inténtalo más tarde."
            case .offline(let service):
                "Sin conexión con \(service.rawValue). Comprueba internet y vuelve a intentarlo."
            case .payloadTooLarge(let service):
                "La foto es demasiado grande para \(service.rawValue). Prueba a recortarla o hacer otra."
            case .httpStatus(let service, let code, let detail):
                detail.map { "\(service.rawValue) devolvió un error (\(code)): \($0)" }
                    ?? "\(service.rawValue) devolvió un error HTTP \(code). Inténtalo más tarde."
            case .invalidResponse(let service):
                "\(service.rawValue) devolvió una respuesta inesperada. Inténtalo más tarde."
            case .noCandidates:
                "Pl@ntNet no reconoce ninguna planta en esta foto. Prueba más cerca de las hojas o escribe la especie."
            }
        }
        if let weatherError = error as? WeatherAdapterError {
            return switch weatherError {
            case .httpStatus(let code): "Open-Meteo devolvió un error HTTP \(code). Usaremos el último dato disponible."
            case .invalidResponse: "Open-Meteo devolvió una respuesta no válida. Inténtalo más tarde."
            }
        }
        if let locationError = error as? LocationSearchError {
            return switch locationError {
            case .notFound: "No encontramos esa dirección. Prueba con tu ciudad o código postal"
            case .offline: "Sin conexión. Conéctate para buscar tu dirección"
            }
        }
        if let currentLocError = error as? CurrentLocationError {
            return switch currentLocError {
            case .permissionDenied: "Activa el permiso de ubicación en los Ajustes del iPhone o escribe tu ciudad a mano"
            case .unavailable: "No pudimos obtener tu ubicación ahora mismo. Prueba a escribir tu ciudad"
            }
        }
        if let headingError = error as? HeadingError {
            return switch headingError {
            case .unavailable: "La brújula no está disponible en este dispositivo. Elige la orientación a mano"
            case .timedOut: "No pudimos leer la brújula a tiempo. Inténtalo de nuevo o elige la orientación a mano"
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
