import Foundation

/// Calculador puro de luz efectiva según latitud, mes/estación, orientación, despeje del cielo,
/// exposición física de la planta y calibración opcional (@REQ-020, @REQ-141).
public enum LightCalculator {
    public static func season(forMonth month: Int, latitude: Double) -> Season {
        let isSouthern = latitude < 0
        switch month {
        case 3...5: return isSouthern ? .autumn : .spring
        case 6...8: return isSouthern ? .winter : .summer
        case 9...11: return isSouthern ? .spring : .autumn
        default: return isSouthern ? .summer : .winter
        }
    }

    public static func isShadedByDeployedAwning(room: Room, allRooms: [Room]) -> Bool {
        if room.hasRetractableAwning && room.isAwningDeployed {
            return true
        }
        if let shadingID = room.shadedByRoomID,
           let parentRoom = allRooms.first(where: { $0.id == shadingID }),
           parentRoom.hasRetractableAwning && parentRoom.isAwningDeployed {
            return true
        }
        return false
    }

    public static func effectiveLightLevel(
        latitude: Double = 40.42,
        month: Int = 4,
        room: Room,
        plantExposure: PlantLightExposure? = nil,
        calibration: LightCalibration = .auto,
        awningDeployed: Bool = false
    ) -> LightLevel {
        let exposure = normalizeExposure(plantExposure, for: room.placement)
        let isSouthern = latitude < 0
        let absLat = abs(latitude)
        let activeSeason = season(forMonth: month, latitude: latitude)

        var score = room.placement == .outdoor ? 2.5 : 1.5
        score += orientationScore(room.orientation, isSouthernHemisphere: isSouthern)
        score += seasonScore(activeSeason, absoluteLatitude: absLat)
        score += obstructionScore(room.skyObstruction)
        score += exposureScore(exposure)
        if awningDeployed {
            score -= 1.0
        }

        var rank = scoreToRank(score)
        if awningDeployed {
            rank = min(rank, 2)
        }

        // Topes físicos antes de aplicar la calibración manual.
        let polarFacing = isPolarFacing(room.orientation, isSouthernHemisphere: isSouthern)
        switch exposure {
        case .outdoorCovered, .nearWindow:
            rank = min(rank, 2)
        case .outdoorShade, .farFromWindow:
            rank = min(rank, 1)
        case .windowSill:
            if polarFacing {
                rank = min(rank, 2)
            }
        case .outdoorFullSky:
            break
        }

        let calibrated = min(max(rank + calibration.rawValue, 0), 3)
        return rankToLightLevel(calibrated)
    }

    public static func effectiveLightLevel(
        latitude: Double,
        date: Date,
        room: Room,
        allRooms: [Room] = [],
        plant: Plant,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> LightLevel {
        let month = calendar.component(.month, from: date)
        let shaded = isShadedByDeployedAwning(room: room, allRooms: allRooms)
        return effectiveLightLevel(
            latitude: latitude,
            month: month,
            room: room,
            plantExposure: plant.lightExposure,
            calibration: plant.lightCalibration,
            awningDeployed: shaded
        )
    }

    public static func roomBaselineLight(
        room: Room,
        allRooms: [Room] = [],
        latitude: Double = 40.42,
        month: Int = 4
    ) -> LightLevel {
        let shaded = isShadedByDeployedAwning(room: room, allRooms: allRooms)
        return effectiveLightLevel(
            latitude: latitude,
            month: month,
            room: room,
            plantExposure: PlantLightExposure.defaultValue(for: room.placement),
            calibration: .auto,
            awningDeployed: shaded
        )
    }

    private static func normalizeExposure(_ exposure: PlantLightExposure?, for placement: RoomPlacement) -> PlantLightExposure {
        guard let exposure else { return PlantLightExposure.defaultValue(for: placement) }
        if (placement == .outdoor) == exposure.isOutdoor {
            return exposure
        }
        return PlantLightExposure.defaultValue(for: placement)
    }

    private static func orientationScore(_ orientation: Orientation, isSouthernHemisphere: Bool) -> Double {
        let towardEquator: Orientation = isSouthernHemisphere ? .north : .south
        let towardPole: Orientation = isSouthernHemisphere ? .south : .north
        let eqEast: Orientation = isSouthernHemisphere ? .northeast : .southeast
        let eqWest: Orientation = isSouthernHemisphere ? .northwest : .southwest
        let poleEast: Orientation = isSouthernHemisphere ? .southeast : .northeast
        let poleWest: Orientation = isSouthernHemisphere ? .southwest : .northwest

        switch orientation {
        case towardEquator: return 1.0
        case eqEast, eqWest: return 0.75
        case .east, .west: return 0.25
        case .unknown: return 0.0
        case poleEast, poleWest: return -0.5
        case towardPole: return -1.0
        default: return 0.0
        }
    }

    private static func isPolarFacing(_ orientation: Orientation, isSouthernHemisphere: Bool) -> Bool {
        if isSouthernHemisphere {
            return orientation == .south || orientation == .southeast || orientation == .southwest
        }
        return orientation == .north || orientation == .northeast || orientation == .northwest
    }

    private static func seasonScore(_ season: Season, absoluteLatitude: Double) -> Double {
        switch season {
        case .summer:
            return 0.5
        case .spring, .autumn:
            return 0.0
        case .winter:
            if absoluteLatitude >= 45.0 { return -0.75 }
            if absoluteLatitude >= 23.5 { return -0.5 }
            return 0.0
        }
    }

    private static func obstructionScore(_ obstruction: SkyObstruction) -> Double {
        switch obstruction {
        case .openSky: 0.75
        case .streetOrBuildings: 0.0
        case .courtyardOrAwning: -1.0
        }
    }

    private static func exposureScore(_ exposure: PlantLightExposure) -> Double {
        switch exposure {
        case .outdoorFullSky: 0.75
        case .outdoorCovered: -0.75
        case .outdoorShade: -1.5
        case .windowSill: 1.0
        case .nearWindow: 0.0
        case .farFromWindow: -1.25
        }
    }

    private static func scoreToRank(_ score: Double) -> Int {
        if score < 0.75 { return 0 }
        if score < 1.85 { return 1 }
        if score < 2.85 { return 2 }
        return 3
    }

    private static func rankToLightLevel(_ rank: Int) -> LightLevel {
        switch rank {
        case 0: .low
        case 1: .medium
        case 2: .bright
        default: .directSun
        }
    }
}
