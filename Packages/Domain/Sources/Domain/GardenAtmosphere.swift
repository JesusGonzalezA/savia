import Foundation

public enum TimeOfDay: String, Sendable, Equatable, CaseIterable {
    case dawn
    case morning
    case afternoon
    case dusk
    case night

    public var displayName: String {
        switch self {
        case .dawn: "Amanecer"
        case .morning: "Mañana"
        case .afternoon: "Tarde"
        case .dusk: "Atardecer"
        case .night: "Noche"
        }
    }

    public var greeting: String {
        switch self {
        case .dawn: "Buenos días, empieza el sol"
        case .morning: "Buena mañana para cuidar"
        case .afternoon: "Buenas tardes en tu jardín"
        case .dusk: "Cae la tarde, momento tranquilo"
        case .night: "Buenas noches, tus plantas descansan"
        }
    }

    public var icon: String {
        switch self {
        case .dawn: "sunrise.fill"
        case .morning: "sun.max.fill"
        case .afternoon: "sun.haze.fill"
        case .dusk: "sunset.fill"
        case .night: "moon.stars.fill"
        }
    }

    public static func from(hour: Int) -> TimeOfDay {
        let normalized = ((hour % 24) + 24) % 24
        switch normalized {
        case 6...8: return .dawn
        case 9...12: return .morning
        case 13...17: return .afternoon
        case 18...20: return .dusk
        default: return .night
        }
    }
}

public enum MoonPhase: String, Sendable, Equatable, CaseIterable {
    case newMoon
    case waxingCrescent
    case firstQuarter
    case waxingGibbous
    case fullMoon
    case waningGibbous
    case lastQuarter
    case waningCrescent

    public var displayName: String {
        switch self {
        case .newMoon: "Luna nueva"
        case .waxingCrescent: "Creciente"
        case .firstQuarter: "Cuarto creciente"
        case .waxingGibbous: "Gibosa creciente"
        case .fullMoon: "Luna llena"
        case .waningGibbous: "Gibosa menguante"
        case .lastQuarter: "Cuarto menguante"
        case .waningCrescent: "Menguante"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .newMoon: "moonphase.new.moon"
        case .waxingCrescent: "moonphase.waxing.crescent"
        case .firstQuarter: "moonphase.first.quarter"
        case .waxingGibbous: "moonphase.waxing.gibbous"
        case .fullMoon: "moonphase.full.moon"
        case .waningGibbous: "moonphase.waning.gibbous"
        case .lastQuarter: "moonphase.last.quarter"
        case .waningCrescent: "moonphase.waning.crescent"
        }
    }

    public var gardeningTip: String {
        switch self {
        case .newMoon: "Buen momento para descansar y limpiar hojas"
        case .waxingCrescent, .firstQuarter, .waxingGibbous: "Energía creciente: ideal para brotes y riego suave"
        case .fullMoon: "Máxima hidratación: evita podas drásticas"
        case .waningGibbous, .lastQuarter, .waningCrescent: "Momento ideal para podas, esquejes y abono suave"
        }
    }
}

public struct MoonInfo: Sendable, Equatable {
    public let phase: MoonPhase
    public let illuminationPercent: Int
    public let ageDays: Double

    /// Duración media del mes sinódico lunar en días.
    public static let synodicMonthDays: Double = 29.53058867

    /// Referencia astronómica de luna nueva: 2000-01-06T18:14:00Z.
    private static let referenceNewMoonTimestamp: TimeInterval = 947_182_440.0

    public init(phase: MoonPhase, illuminationPercent: Int, ageDays: Double) {
        self.phase = phase
        self.illuminationPercent = min(max(illuminationPercent, 0), 100)
        self.ageDays = ageDays
    }

    public static func calculate(for date: Date = Date()) -> MoonInfo {
        let elapsedDays = (date.timeIntervalSince1970 - referenceNewMoonTimestamp) / 86_400.0
        let rawCycle = elapsedDays.truncatingRemainder(dividingBy: synodicMonthDays)
        let ageDays = rawCycle >= 0 ? rawCycle : rawCycle + synodicMonthDays
        let fraction = ageDays / synodicMonthDays
        let illumination = Int((((1.0 - cos(2.0 * Double.pi * fraction)) / 2.0) * 100.0).rounded())

        let sector = Int(((fraction * 8.0) + 0.5).truncatingRemainder(dividingBy: 8.0))
        let phase: MoonPhase = switch sector {
        case 0: .newMoon
        case 1: .waxingCrescent
        case 2: .firstQuarter
        case 3: .waxingGibbous
        case 4: .fullMoon
        case 5: .waningGibbous
        case 6: .lastQuarter
        default: .waningCrescent
        }
        return MoonInfo(phase: phase, illuminationPercent: illumination, ageDays: ageDays)
    }
}

public struct GardenAtmosphere: Sendable, Equatable {
    public let season: Season
    public let seasonDisplayName: String
    public let seasonIcon: String
    public let seasonNote: String
    public let timeOfDay: TimeOfDay
    public let moon: MoonInfo

    public init(
        season: Season,
        seasonDisplayName: String,
        seasonIcon: String,
        seasonNote: String,
        timeOfDay: TimeOfDay,
        moon: MoonInfo
    ) {
        self.season = season
        self.seasonDisplayName = seasonDisplayName
        self.seasonIcon = seasonIcon
        self.seasonNote = seasonNote
        self.timeOfDay = timeOfDay
        self.moon = moon
    }

    public static func current(
        date: Date = Date(),
        latitude: Double = 40.42,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> GardenAtmosphere {
        let month = calendar.component(.month, from: date)
        let hour = calendar.component(.hour, from: date)
        let season = LightCalculator.season(forMonth: month, latitude: latitude)
        let timeOfDay = TimeOfDay.from(hour: hour)
        let moon = MoonInfo.calculate(for: date)

        let (name, icon, note): (String, String, String) = switch season {
        case .spring: ("Primavera", "camera.macro", "Época de brotes y mayor ritmo de riego")
        case .summer: ("Verano", "sun.max.fill", "Vigila el sol fuerte y la evaporación")
        case .autumn: ("Otoño", "leaf.fill", "Los días se acortan y baja la sed")
        case .winter: ("Invierno", "snowflake", "Reposo suave: riega menos y sin abono")
        }

        return GardenAtmosphere(
            season: season,
            seasonDisplayName: name,
            seasonIcon: icon,
            seasonNote: note,
            timeOfDay: timeOfDay,
            moon: moon
        )
    }
}
