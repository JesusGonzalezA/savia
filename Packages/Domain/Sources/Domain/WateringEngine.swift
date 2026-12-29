import Foundation

public enum Season: String, Sendable, Equatable, Codable {
    case spring
    case summer
    case autumn
    case winter
}

public enum ActiveClimateMode: Sendable, Equatable {
    case none
    case heating(targetCelsius: Double)
    case cooling(targetCelsius: Double)
}

public enum SubstrateMoistureCheck: String, Sendable, Equatable, CaseIterable {
    case dry
    case slightlyMoist
    case wet

    public var displayName: String {
        switch self {
        case .dry: "Seca"
        case .slightlyMoist: "Algo húmeda"
        case .wet: "Húmeda o mojada"
        }
    }

    public var detail: String {
        switch self {
        case .dry: "Toca regar ahora"
        case .slightlyMoist: "Esperamos 2 días y volvemos a revisar"
        case .wet: "No riegues todavía; revisamos en 3 días"
        }
    }

    public var postponeDays: Int {
        switch self {
        case .dry: 0
        case .slightlyMoist: 2
        case .wet: 3
        }
    }
}

public struct WateringProfile: Sendable, Equatable, Codable {
    public let baseIntervalDays: Int
    public let baseAmountMilliliters: Int

    public init(baseIntervalDays: Int, baseAmountMilliliters: Int) {
        self.baseIntervalDays = max(1, baseIntervalDays)
        self.baseAmountMilliliters = max(20, baseAmountMilliliters)
    }

    /// Nivel visual de sed (1 a 4 gotas) para cartas del Herbario Pokédex (@REQ-053).
    public var waterNeedDots: Int {
        switch baseIntervalDays {
        case ...4: 4
        case 5...8: 3
        case 9...14: 2
        default: 1
        }
    }

    public static let monstera = WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 350)
    public static let cactus = WateringProfile(baseIntervalDays: 21, baseAmountMilliliters: 80)
    public static let rosemary = WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 250)

    /// Perfil base consultando primero el catálogo local de especies comunes.
    public static func forSpecies(_ scientificName: String) -> WateringProfile {
        if let entry = LocalPlantCatalog.entry(for: scientificName) {
            return entry.wateringProfile
        }
        let lower = scientificName.lowercased()
        if lower.contains("cactus") || lower.contains("opuntia") || lower.contains("echeveria") || lower.contains("aloe") || lower.contains("sedum") {
            return .cactus
        }
        if lower.contains("rosmarinus") || lower.contains("salvia") || lower.contains("lavandula") || lower.contains("thymus") || lower.contains("romero") {
            return .rosemary
        }
        if lower.contains("monstera") || lower.contains("calathea") || lower.contains("epipremnum") || lower.contains("pothos") || lower.contains("goeppertia") {
            return .monstera
        }
        return WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 250)
    }
}

public struct ScheduledWateringEvent: Identifiable, Sendable, Equatable {
    public let id: String
    public let plantID: UUID
    public let plantDisplayName: String
    public let roomName: String
    public let date: Date
    public let amountMilliliters: Int
    public let intervalDays: Int
    public let postponedForRain: Bool
    public let isCompleted: Bool

    public init(
        plantID: UUID,
        plantDisplayName: String,
        roomName: String,
        date: Date,
        amountMilliliters: Int,
        intervalDays: Int,
        postponedForRain: Bool = false,
        isCompleted: Bool = false
    ) {
        self.id = "\(plantID.uuidString)-\(Int(date.timeIntervalSince1970))-\(isCompleted ? "done" : "due")"
        self.plantID = plantID
        self.plantDisplayName = plantDisplayName
        self.roomName = roomName
        self.date = date
        self.amountMilliliters = amountMilliliters
        self.intervalDays = intervalDays
        self.postponedForRain = postponedForRain
        self.isCompleted = isCompleted
    }
}

public struct WateringTask: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let plantID: UUID
    public let plantDisplayName: String
    public let roomName: String
    public let amountMilliliters: Int
    public let intervalDays: Int
    public let dueDate: Date
    public let postponedForRain: Bool
    public let postponeReason: String?
    public let postponeDays: Int

    public init(
        plantID: UUID,
        plantDisplayName: String,
        roomName: String,
        amountMilliliters: Int,
        intervalDays: Int,
        dueDate: Date,
        postponedForRain: Bool,
        postponeReason: String?,
        postponeDays: Int
    ) {
        self.id = plantID
        self.plantID = plantID
        self.plantDisplayName = plantDisplayName
        self.roomName = roomName
        self.amountMilliliters = amountMilliliters
        self.intervalDays = intervalDays
        self.dueDate = dueDate
        self.postponedForRain = postponedForRain
        self.postponeReason = postponeReason
        self.postponeDays = postponeDays
    }
}

public struct TodayWateringPlan: Sendable, Equatable {
    public let dueToday: [WateringTask]
    public let postponedByRain: [WateringTask]
    public let nextUpcomingDate: Date?

    public init(
        dueToday: [WateringTask] = [],
        postponedByRain: [WateringTask] = [],
        nextUpcomingDate: Date? = nil
    ) {
        self.dueToday = dueToday
        self.postponedByRain = postponedByRain
        self.nextUpcomingDate = nextUpcomingDate
    }

    public static let empty = TodayWateringPlan()
}

public struct WateringRecommendation: Sendable, Equatable {
    public let intervalDays: Int
    public let amountMilliliters: Int
    public let postponedForRain: Bool
    public let postponeReason: String?
    public let postponeDays: Int

    public init(
        intervalDays: Int,
        amountMilliliters: Int,
        postponedForRain: Bool = false,
        postponeReason: String? = nil,
        postponeDays: Int = 0
    ) {
        self.intervalDays = intervalDays
        self.amountMilliliters = amountMilliliters
        self.postponedForRain = postponedForRain
        self.postponeReason = postponeReason
        self.postponeDays = postponeDays
    }
}

/// Motor puro de cálculo de riego (@REQ-100, @REQ-101).
public enum WateringEngine {
    /// Lluvia mínima (mm en 24h) para considerar que riega de forma suficiente una planta de exterior expuesta.
    public static let sufficientRainMillimeters: Double = 5.0
    public static let heatingOutdoorThresholdCelsius: Double = 16.0
    public static let coolingOutdoorThresholdCelsius: Double = 27.0

    public static func activeClimateMode(
        for room: Room,
        maxOutdoorTemperatureCelsius: Double
    ) -> ActiveClimateMode {
        guard room.placement == .indoor else { return .none }
        if room.effectiveHasHeating && maxOutdoorTemperatureCelsius < heatingOutdoorThresholdCelsius {
            return .heating(targetCelsius: room.heatingTemperatureCelsius)
        }
        if room.effectiveHasCooling && maxOutdoorTemperatureCelsius > coolingOutdoorThresholdCelsius {
            return .cooling(targetCelsius: room.coolingTemperatureCelsius)
        }
        return .none
    }

    public static func postponedDate(
        for moisture: SubstrateMoistureCheck,
        from referenceDate: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Date {
        let start = calendar.startOfDay(for: referenceDate)
        guard moisture.postponeDays > 0 else { return start }
        return calendar.date(byAdding: .day, value: moisture.postponeDays, to: start) ?? start
    }

    public static func activeClimateMode(
        for room: Room,
        weather: DailyWeatherSummary
    ) -> ActiveClimateMode {
        activeClimateMode(for: room, maxOutdoorTemperatureCelsius: weather.maxTemperatureCelsius)
    }

    public static func calculate(
        profile: WateringProfile,
        room: Room,
        plant: Plant? = nil,
        effectiveLight: LightLevel? = nil,
        season: Season,
        weather: DailyWeatherSummary,
        adaptiveAdjustment: AdaptiveWateringAdjustment? = nil
    ) -> WateringRecommendation {
        var interval = Double(profile.baseIntervalDays)
        var amount = Double(profile.baseAmountMilliliters)

        let resolvedLight = effectiveLight ?? LightCalculator.effectiveLightLevel(
            latitude: 40.42,
            month: monthForSeason(season),
            room: room,
            plantExposure: plant?.lightExposure,
            calibration: plant?.lightCalibration ?? .auto
        )

        // 1. Estancia: exterior y mayor luz calculada aceleran la evaporación.
        if room.placement == .outdoor {
            interval *= 0.80
            amount *= 1.15
        }
        switch resolvedLight {
        case .low:
            interval *= 1.15
            amount *= 0.90
        case .medium:
            break
        case .bright:
            interval *= 0.90
            amount *= 1.05
        case .directSun:
            interval *= 0.80
            amount *= 1.15
        }

        // 2. Tamaño de planta/maceta y retención si tiene plato de agua.
        let size = plant?.size ?? .medium
        amount *= size.waterMultiplier
        interval *= size.intervalMultiplier
        if plant?.hasDrainageSaucer == true {
            interval *= 1.05
        }

        // 3. Climatización interior activa según temperatura exterior, temperatura objetivo y proximidad directa.
        switch activeClimateMode(for: room, weather: weather) {
        case .heating(let target):
            interval *= max(0.75, 0.88 - max(0.0, target - 20.0) * 0.015)
            if plant?.climateExposure.isExposedToHeating == true {
                interval *= 0.85
            }
        case .cooling(let target):
            interval *= max(0.75, 0.88 - max(0.0, 25.0 - target) * 0.015)
            if plant?.climateExposure.isExposedToCooling == true {
                interval *= 0.85
            }
        case .none:
            break
        }

        // 3. Humedad: exterior desde Open-Meteo; interior desde percepción manual opcional.
        if room.placement == .outdoor {
            if let rh = weather.relativeHumidityPercent {
                if rh < 35.0 {
                    interval *= 0.92
                } else if rh > 80.0 {
                    interval *= 1.08
                }
            }
        } else {
            switch room.perceivedHumidity {
            case .dry: interval *= 0.92
            case .humid: interval *= 1.08
            case .normal, .unspecified: break
            }
        }

        // 4. Evapotranspiración (ET₀) (afecta sobre todo a exterior, y parcialmente a interior).
        let et0 = weather.evapotranspirationMillimeters
        let etFactor = room.placement == .outdoor ? 1.0 : 0.35
        if et0 >= 5.0 {
            interval *= (1.0 - 0.25 * etFactor)
            amount *= (1.0 + 0.20 * etFactor)
        } else if et0 <= 1.5 {
            interval *= (1.0 + 0.30 * etFactor)
            amount *= (1.0 - 0.15 * etFactor)
        }

        // 4b. Ajuste bayesiano aprendido del histórico y feedback del usuario (@REQ-100).
        if let adaptiveAdjustment {
            interval *= adaptiveAdjustment.intervalMultiplier
            amount *= adaptiveAdjustment.amountMultiplier
        }

        let finalInterval = max(1, Int(interval.rounded()))
        let finalAmount = max(20, Int((amount / 10.0).rounded()) * 10)

        // 5. Posponer por lluvia solo en exterior si realmente le llega la lluvia (@REQ-101).
        let receivesRain = plant?.lightExposure.receivesRain ?? true
        if room.placement == .outdoor && receivesRain && weather.expectedRainMillimetersTomorrow >= sufficientRainMillimeters {
            let extraDays = weather.expectedRainMillimetersTomorrow >= 15.0 ? 3 : 2
            return WateringRecommendation(
                intervalDays: finalInterval,
                amountMilliliters: finalAmount,
                postponedForRain: true,
                postponeReason: "Previsión de lluvia",
                postponeDays: extraDays
            )
        }

        return WateringRecommendation(
            intervalDays: finalInterval,
            amountMilliliters: finalAmount
        )
    }

    public static func nextWateringDate(
        from referenceDate: Date,
        intervalDays: Int,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Date {
        calendar.date(byAdding: .day, value: max(1, intervalDays), to: referenceDate) ?? referenceDate
    }

    public static func currentSeason(
        for date: Date,
        latitude: Double = 40.42,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Season {
        LightCalculator.season(forMonth: calendar.component(.month, from: date), latitude: latitude)
    }

    /// Calcula el plan de riego para hoy separando tareas pendientes de las pospuestas por lluvia (@REQ-102).
    public static func planForToday(
        plants: [Plant],
        rooms: [Room],
        weather: DailyWeatherSummary,
        now: Date,
        latitude: Double = 40.42,
        wateringHistoryByPlant: [UUID: [WateringHistoryEvent]] = [:],
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> TodayWateringPlan {
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        let displayNames = PlantCatalog.displayNames(for: plants)
        let month = calendar.component(.month, from: now)
        let season = LightCalculator.season(forMonth: month, latitude: latitude)
        let startOfToday = calendar.startOfDay(for: now)

        var dueToday: [WateringTask] = []
        var postponedByRain: [WateringTask] = []
        var nextUpcomingDate: Date?

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let profile = WateringProfile.forSpecies(plant.species.scientificName)
            let awningDeployed = LightCalculator.isShadedByDeployedAwning(room: room, allRooms: rooms)
            let effectiveLight = LightCalculator.effectiveLightLevel(
                latitude: latitude,
                month: month,
                room: room,
                plantExposure: plant.lightExposure,
                calibration: plant.lightCalibration,
                awningDeployed: awningDeployed
            )
            let adaptive = wateringHistoryByPlant[plant.id].map { AdaptiveWateringLearner.estimate(from: $0) }
            let baseRecommendation = calculate(
                profile: profile,
                room: room,
                plant: plant,
                effectiveLight: effectiveLight,
                season: season,
                weather: weather,
                adaptiveAdjustment: adaptive
            )
            let effectiveInterval = plant.customWateringIntervalDays ?? baseRecommendation.intervalDays
            let name = displayNames[plant.id] ?? plant.baseDisplayName

            if let scheduled = plant.nextWateringDate,
               calendar.startOfDay(for: scheduled) > startOfToday {
                if let currentNext = nextUpcomingDate {
                    if scheduled < currentNext { nextUpcomingDate = scheduled }
                } else {
                    nextUpcomingDate = scheduled
                }
                continue
            }

            let task = WateringTask(
                plantID: plant.id,
                plantDisplayName: name,
                roomName: room.name,
                amountMilliliters: baseRecommendation.amountMilliliters,
                intervalDays: effectiveInterval,
                dueDate: plant.nextWateringDate ?? startOfToday,
                postponedForRain: baseRecommendation.postponedForRain,
                postponeReason: baseRecommendation.postponeReason,
                postponeDays: baseRecommendation.postponeDays
            )
            if baseRecommendation.postponedForRain {
                postponedByRain.append(task)
            } else {
                dueToday.append(task)
            }
        }

        dueToday.sort { $0.plantDisplayName.localizedCaseInsensitiveCompare($1.plantDisplayName) == .orderedAscending }
        postponedByRain.sort { $0.plantDisplayName.localizedCaseInsensitiveCompare($1.plantDisplayName) == .orderedAscending }

        return TodayWateringPlan(
            dueToday: dueToday,
            postponedByRain: postponedByRain,
            nextUpcomingDate: nextUpcomingDate
        )
    }

    /// Proyecta el calendario de próximos riegos durante `days` días agrupados por fecha (inicio de día).
    public static func upcomingSchedule(
        plants: [Plant],
        rooms: [Room],
        weather: DailyWeatherSummary,
        from now: Date,
        days: Int = 60,
        latitude: Double = 40.42,
        wateringHistoryByPlant: [UUID: [WateringHistoryEvent]] = [:],
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> [Date: [ScheduledWateringEvent]] {
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        let displayNames = PlantCatalog.displayNames(for: plants)
        let month = calendar.component(.month, from: now)
        let season = LightCalculator.season(forMonth: month, latitude: latitude)
        let startOfToday = calendar.startOfDay(for: now)
        guard let endDate = calendar.date(byAdding: .day, value: max(1, days), to: startOfToday) else {
            return [:]
        }

        var schedule: [Date: [ScheduledWateringEvent]] = [:]

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let profile = WateringProfile.forSpecies(plant.species.scientificName)
            let awningDeployed = LightCalculator.isShadedByDeployedAwning(room: room, allRooms: rooms)
            let effectiveLight = LightCalculator.effectiveLightLevel(
                latitude: latitude,
                month: month,
                room: room,
                plantExposure: plant.lightExposure,
                calibration: plant.lightCalibration,
                awningDeployed: awningDeployed
            )
            let adaptive = wateringHistoryByPlant[plant.id].map { AdaptiveWateringLearner.estimate(from: $0) }
            let baseRecommendation = calculate(
                profile: profile,
                room: room,
                plant: plant,
                effectiveLight: effectiveLight,
                season: season,
                weather: weather,
                adaptiveAdjustment: adaptive
            )
            let interval = max(1, plant.customWateringIntervalDays ?? baseRecommendation.intervalDays)
            let name = displayNames[plant.id] ?? plant.baseDisplayName

            var cursor = max(startOfToday, calendar.startOfDay(for: plant.nextWateringDate ?? startOfToday))
            if cursor == startOfToday && baseRecommendation.postponedForRain {
                cursor = calendar.date(byAdding: .day, value: max(1, baseRecommendation.postponeDays), to: startOfToday) ?? cursor
            }

            while cursor <= endDate {
                let event = ScheduledWateringEvent(
                    plantID: plant.id,
                    plantDisplayName: name,
                    roomName: room.name,
                    date: cursor,
                    amountMilliliters: baseRecommendation.amountMilliliters,
                    intervalDays: interval
                )
                schedule[cursor, default: []].append(event)
                guard let next = calendar.date(byAdding: .day, value: interval, to: cursor) else { break }
                cursor = next
            }
        }

        for day in schedule.keys {
            schedule[day]?.sort { $0.plantDisplayName.localizedCaseInsensitiveCompare($1.plantDisplayName) == .orderedAscending }
        }
        return schedule
    }

    /// Agrupa por día (inicio de día) todos los riegos ya realizados a partir del histórico
    /// (e incluye `lastWateredAt` si existía un riego previo sin evento en el histórico).
    public static func completedWateringHistoryByDay(
        plants: [Plant],
        rooms: [Room],
        wateringHistoryByPlant: [UUID: [WateringHistoryEvent]],
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> [Date: [ScheduledWateringEvent]] {
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        let displayNames = PlantCatalog.displayNames(for: plants)
        var byDay: [Date: [ScheduledWateringEvent]] = [:]

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let name = displayNames[plant.id] ?? plant.baseDisplayName
            let profile = WateringProfile.forSpecies(plant.species.scientificName)
            let historyEvents = (wateringHistoryByPlant[plant.id] ?? []).filter { $0.kind == .watered }

            var recordedDays: Set<Date> = []
            for event in historyEvents {
                let day = calendar.startOfDay(for: event.date)
                // Evita duplicar la misma planta dos veces el mismo día en el calendario
                guard recordedDays.insert(day).inserted else { continue }
                let item = ScheduledWateringEvent(
                    plantID: plant.id,
                    plantDisplayName: name,
                    roomName: room.name,
                    date: day,
                    amountMilliliters: event.amountMilliliters ?? profile.baseAmountMilliliters,
                    intervalDays: event.intervalDaysUsed ?? plant.customWateringIntervalDays ?? profile.baseIntervalDays,
                    isCompleted: true
                )
                byDay[day, default: []].append(item)
            }

            if let lastWatered = plant.lastWateredAt {
                let day = calendar.startOfDay(for: lastWatered)
                if recordedDays.insert(day).inserted {
                    let item = ScheduledWateringEvent(
                        plantID: plant.id,
                        plantDisplayName: name,
                        roomName: room.name,
                        date: day,
                        amountMilliliters: profile.baseAmountMilliliters,
                        intervalDays: plant.customWateringIntervalDays ?? profile.baseIntervalDays,
                        isCompleted: true
                    )
                    byDay[day, default: []].append(item)
                }
            }
        }

        for day in byDay.keys {
            byDay[day]?.sort { $0.plantDisplayName.localizedCaseInsensitiveCompare($1.plantDisplayName) == .orderedAscending }
        }
        return byDay
    }

    /// Nivel estimado de hidratación actual (0.15 sedienta ... 1.0 recién regada) para visualización viva.
    public static func hydrationLevel(
        for plant: Plant,
        intervalDays: Int,
        now: Date,
        calendar: Calendar = .current
    ) -> Double {
        if let last = plant.lastWateredAt, calendar.isDate(last, inSameDayAs: now) {
            return 1.0
        }
        let today = calendar.startOfDay(for: now)
        guard let next = plant.nextWateringDate else {
            return 0.18
        }
        let nextDay = calendar.startOfDay(for: next)
        let remaining = calendar.dateComponents([.day], from: today, to: nextDay).day ?? 0
        if remaining <= 0 {
            return 0.18
        }
        let ratio = Double(remaining) / Double(max(1, intervalDays))
        return min(0.96, max(0.24, ratio))
    }

    private static func monthForSeason(_ season: Season) -> Int {
        switch season {
        case .spring: 4
        case .summer: 7
        case .autumn: 10
        case .winter: 1
        }
    }
}
