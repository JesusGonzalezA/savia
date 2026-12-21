import Foundation

public enum CareActionKind: String, Sendable, Equatable, Codable {
    case fertilize
    case pestPrevention

    public var displayName: String {
        switch self {
        case .fertilize: "Abonar / fertilizar"
        case .pestPrevention: "Preventivo antiplagas"
        }
    }
}

public struct CareRecommendation: Identifiable, Sendable, Equatable {
    public let id: String
    public let plantID: UUID
    public let plantDisplayName: String
    public let roomName: String
    public let kind: CareActionKind
    public let dueDate: Date
    public let isDueToday: Bool
    public let detailMessage: String

    public init(
        plantID: UUID,
        plantDisplayName: String,
        roomName: String,
        kind: CareActionKind,
        dueDate: Date,
        isDueToday: Bool,
        detailMessage: String
    ) {
        self.id = "\(plantID.uuidString)-\(kind.rawValue)"
        self.plantID = plantID
        self.plantDisplayName = plantDisplayName
        self.roomName = roomName
        self.kind = kind
        self.dueDate = dueDate
        self.isDueToday = isDueToday
        self.detailMessage = detailMessage
    }
}

public struct PlantCareStatus: Sendable, Equatable {
    public let nextFertilizeDate: Date?
    public let fertilizeSummary: String
    public let nextPreventiveDate: Date
    public let preventiveSummary: String

    public init(
        nextFertilizeDate: Date?,
        fertilizeSummary: String,
        nextPreventiveDate: Date,
        preventiveSummary: String
    ) {
        self.nextFertilizeDate = nextFertilizeDate
        self.fertilizeSummary = fertilizeSummary
        self.nextPreventiveDate = nextPreventiveDate
        self.preventiveSummary = preventiveSummary
    }
}

/// Planificador puro de abono/fertilización y preventivo antiplagas según estación y ubicación.
public enum CareScheduler {
    public static func status(
        for plant: Plant,
        in room: Room,
        now: Date,
        latitude: Double = 40.42,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> PlantCareStatus {
        let month = calendar.component(.month, from: now)
        let season = LightCalculator.season(forMonth: month, latitude: latitude)
        let startOfToday = calendar.startOfDay(for: now)
        let profile = WateringProfile.forSpecies(plant.species.scientificName)

        // 1. Abono / fertilización
        let nextFertilizeDate: Date?
        let fertilizeSummary: String
        if season == .winter {
            nextFertilizeDate = nil
            fertilizeSummary = "En reposo invernal: sin abono hasta primavera."
        } else {
            let intervalDays: Int
            if season == .autumn {
                intervalDays = 45
            } else {
                intervalDays = profile.baseIntervalDays >= 14 ? 30 : 15
            }
            let dueDate: Date
            if let last = plant.lastFertilizedAt {
                dueDate = calendar.date(byAdding: .day, value: intervalDays, to: calendar.startOfDay(for: last)) ?? startOfToday
            } else {
                dueDate = startOfToday
            }
            nextFertilizeDate = dueDate
            if dueDate <= startOfToday {
                fertilizeSummary = "Recomendado hoy (cada \(intervalDays) días en esta época)."
            } else {
                let remaining = max(1, calendar.dateComponents([.day], from: startOfToday, to: dueDate).day ?? 1)
                fertilizeSummary = "En \(remaining) días (cada \(intervalDays) días)."
            }
        }

        // 2. Preventivo antiplagas (revisión de envés, jabón potásico / aceite de neem preventivo)
        let preventiveInterval: Int
        if season == .spring || season == .summer {
            preventiveInterval = room.placement == .outdoor ? 21 : 30
        } else {
            preventiveInterval = 45
        }
        let nextPreventiveDate: Date
        if let last = plant.lastPreventiveTreatmentAt {
            nextPreventiveDate = calendar.date(byAdding: .day, value: preventiveInterval, to: calendar.startOfDay(for: last)) ?? startOfToday
        } else {
            nextPreventiveDate = startOfToday
        }
        let preventiveSummary: String
        if nextPreventiveDate <= startOfToday {
            preventiveSummary = "Revisa el envés y aplica preventivo si procede (cada \(preventiveInterval) días)."
        } else {
            let remaining = max(1, calendar.dateComponents([.day], from: startOfToday, to: nextPreventiveDate).day ?? 1)
            preventiveSummary = "En \(remaining) días (cada \(preventiveInterval) días)."
        }

        return PlantCareStatus(
            nextFertilizeDate: nextFertilizeDate,
            fertilizeSummary: fertilizeSummary,
            nextPreventiveDate: nextPreventiveDate,
            preventiveSummary: preventiveSummary
        )
    }

    public static func dueRecommendations(
        plants: [Plant],
        rooms: [Room],
        now: Date,
        latitude: Double = 40.42,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> [CareRecommendation] {
        let roomsByID = Dictionary(uniqueKeysWithValues: rooms.map { ($0.id, $0) })
        let displayNames = PlantCatalog.displayNames(for: plants)
        let startOfToday = calendar.startOfDay(for: now)
        var recommendations: [CareRecommendation] = []

        for plant in plants {
            guard let room = roomsByID[plant.roomID] else { continue }
            let name = displayNames[plant.id] ?? plant.baseDisplayName
            let st = status(for: plant, in: room, now: now, latitude: latitude, calendar: calendar)

            if let fertDate = st.nextFertilizeDate, fertDate <= startOfToday {
                recommendations.append(
                    CareRecommendation(
                        plantID: plant.id,
                        plantDisplayName: name,
                        roomName: room.name,
                        kind: .fertilize,
                        dueDate: fertDate,
                        isDueToday: true,
                        detailMessage: "Toca abono diluido en el agua de riego."
                    )
                )
            }
            if st.nextPreventiveDate <= startOfToday {
                recommendations.append(
                    CareRecommendation(
                        plantID: plant.id,
                        plantDisplayName: name,
                        roomName: room.name,
                        kind: .pestPrevention,
                        dueDate: st.nextPreventiveDate,
                        isDueToday: true,
                        detailMessage: "Revisa hojas/envés; usa jabón potásico o neem si hace falta."
                    )
                )
            }
        }

        recommendations.sort {
            if $0.kind != $1.kind { return $0.kind.rawValue < $1.kind.rawValue }
            return $0.plantDisplayName.localizedCaseInsensitiveCompare($1.plantDisplayName) == .orderedAscending
        }
        return recommendations
    }
}
