import Foundation

public enum Season: String, Sendable, Equatable, Codable {
    case spring
    case summer
    case autumn
    case winter
}

public struct WateringProfile: Sendable, Equatable, Codable {
    public let baseIntervalDays: Int
    public let baseAmountMilliliters: Int

    public init(baseIntervalDays: Int, baseAmountMilliliters: Int) {
        self.baseIntervalDays = max(1, baseIntervalDays)
        self.baseAmountMilliliters = max(20, baseAmountMilliliters)
    }

    public static let monstera = WateringProfile(baseIntervalDays: 7, baseAmountMilliliters: 350)
    public static let cactus = WateringProfile(baseIntervalDays: 21, baseAmountMilliliters: 80)
    public static let rosemary = WateringProfile(baseIntervalDays: 8, baseAmountMilliliters: 250)

    /// Perfil base heurístico a partir del nombre científico de la especie.
    public static func forSpecies(_ scientificName: String) -> WateringProfile {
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
    /// Lluvia mínima (mm en 24h) para considerar que riega de forma suficiente una planta de exterior.
    public static let sufficientRainMillimeters: Double = 5.0

    public static func calculate(
        profile: WateringProfile,
        room: Room,
        season: Season,
        weather: DailyWeatherSummary
    ) -> WateringRecommendation {
        var interval = Double(profile.baseIntervalDays)
        var amount = Double(profile.baseAmountMilliliters)

        // 1. Estancia: exterior y mayor luz aceleran la evaporación.
        if room.placement == .outdoor {
            interval *= 0.80
            amount *= 1.15
        }
        switch room.lightLevel {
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

        // 2. Climatización interior: calefacción en invierno o aire acondicionado en verano resecan el aire.
        if room.placement == .indoor {
            if (season == .winter && room.hasHeating) || (season == .summer && room.hasAirConditioning) {
                interval *= 0.85
            }
        }

        // 3. Evapotranspiración (ET₀) y estación (afecta sobre todo a exterior, y parcialmente a interior).
        let et0 = weather.evapotranspirationMillimeters
        let etFactor = room.placement == .outdoor ? 1.0 : 0.35
        if et0 >= 5.0 {
            interval *= (1.0 - 0.25 * etFactor)
            amount *= (1.0 + 0.20 * etFactor)
        } else if et0 <= 1.5 {
            interval *= (1.0 + 0.30 * etFactor)
            amount *= (1.0 - 0.15 * etFactor)
        }

        let finalInterval = max(1, Int(interval.rounded()))
        let finalAmount = max(20, Int((amount / 10.0).rounded()) * 10)

        // 4. Posponer por lluvia solo en exterior si supera el umbral mínimo (@REQ-101).
        if room.placement == .outdoor && weather.expectedRainMillimetersTomorrow >= sufficientRainMillimeters {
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
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Season {
        switch calendar.component(.month, from: date) {
        case 3...5: .spring
        case 6...8: .summer
        case 9...11: .autumn
        default: .winter
        }
    }

    /// Calcula el plan de riego para hoy separando tareas pendientes de las pospuestas por lluvia (@REQ-102).
    public static func planForToday(
        plants: [Plant],
        rooms: [Room],
        weather: DailyWeatherSummary,
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> TodayWateringPlan {
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        let displayNames = PlantCatalog.displayNames(for: plants)
        let season = currentSeason(for: now, calendar: calendar)
        let startOfToday = calendar.startOfDay(for: now)

        var dueToday: [WateringTask] = []
        var postponedByRain: [WateringTask] = []
        var nextUpcomingDate: Date?

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let profile = WateringProfile.forSpecies(plant.species.scientificName)
            let baseRecommendation = calculate(
                profile: profile,
                room: room,
                season: season,
                weather: weather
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
}
