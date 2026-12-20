import Foundation

public enum PlantSymptom: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case yellowLeaves
    case brownSpots
    case pests
    case droopingLeaves
    case crispyTips
    case soilMold

    public var title: String {
        switch self {
        case .yellowLeaves: "Hojas amarillas"
        case .brownSpots: "Manchas marrones"
        case .pests: "Bichitos o telarañas"
        case .droopingLeaves: "Hojas caídas o blandas"
        case .crispyTips: "Puntas secas"
        case .soilMold: "Moho en la tierra"
        }
    }

    public var hint: String {
        switch self {
        case .yellowLeaves: "Desde abajo o bordes"
        case .brownSpots: "Secas o blandas"
        case .pests: "Envés o tallos"
        case .droopingLeaves: "Sin firmeza"
        case .crispyTips: "Bordes crujientes"
        case .soilMold: "Capa blanca o gris"
        }
    }

    public var icon: String {
        switch self {
        case .yellowLeaves: "leaf.fill"
        case .brownSpots: "circle.dotted"
        case .pests: "ant.fill"
        case .droopingLeaves: "arrow.down.circle"
        case .crispyTips: "sun.max"
        case .soilMold: "aqi.medium"
        }
    }
}

public enum DiagnosisValidationError: Error, Sendable, Equatable {
    case noSymptoms
    case invalidPhotoCount
    case invalidFollowUpDays
    case diagnosisNotFound
}

/// Petición segura al doctor de plantas: solo contiene especie, síntomas, nota opcional y 1–3 fotos limpias.
/// Nunca incluye ubicación, dirección, nombre de casa ni estancia (@REQ-120).
public struct DiagnosisRequest: Sendable, Equatable {
    public let speciesScientificName: String
    public let symptoms: [PlantSymptom]
    public let note: String?
    public let photos: [SanitizedPhoto]

    public init(
        speciesScientificName: String,
        symptoms: [PlantSymptom],
        note: String? = nil,
        photos: [SanitizedPhoto]
    ) throws {
        guard !symptoms.isEmpty else {
            throw DiagnosisValidationError.noSymptoms
        }
        guard (1...3).contains(photos.count) else {
            throw DiagnosisValidationError.invalidPhotoCount
        }
        let cleanedNote = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.speciesScientificName = speciesScientificName.trimmingCharacters(in: .whitespacesAndNewlines)
        self.symptoms = symptoms
        self.note = (cleanedNote?.isEmpty == false) ? cleanedNote : nil
        self.photos = photos
    }
}

public enum DiagnosisSeverity: String, Sendable, Equatable, Codable {
    case low
    case medium
    case high

    public var displayName: String {
        switch self {
        case .low: "Gravedad baja"
        case .medium: "Gravedad media"
        case .high: "Gravedad alta"
        }
    }
}

public struct DiagnosisResult: Sendable, Equatable, Codable {
    public let primaryHypothesis: String
    public let confidence: Double
    public let severity: DiagnosisSeverity
    public let ruledOutCauses: [String]
    public let observations: [String]
    public let actionSteps: [String]
    public let suggestedIntervalDays: Int?
    public let suggestedFollowUpDays: Int

    public init(
        primaryHypothesis: String,
        confidence: Double,
        severity: DiagnosisSeverity,
        ruledOutCauses: [String] = [],
        observations: [String] = [],
        actionSteps: [String],
        suggestedIntervalDays: Int? = nil,
        suggestedFollowUpDays: Int = 5
    ) {
        self.primaryHypothesis = primaryHypothesis
        self.confidence = min(max(confidence, 0.0), 1.0)
        self.severity = severity
        self.ruledOutCauses = ruledOutCauses
        self.observations = observations
        self.actionSteps = actionSteps
        self.suggestedIntervalDays = suggestedIntervalDays.map { max(1, $0) }
        self.suggestedFollowUpDays = [3, 5, 7].contains(suggestedFollowUpDays) ? suggestedFollowUpDays : 5
    }

    public var confidencePercent: Int {
        Int((confidence * 100.0).rounded())
    }
}

public struct DiagnosisRecord: Identifiable, Sendable, Equatable, Codable {
    public static let allowedFollowUpDays = [3, 5, 7]

    public let id: UUID
    public let plantID: UUID
    public let createdAt: Date
    public let symptoms: [PlantSymptom]
    public let note: String?
    public var initialPhotoData: Data?
    public let result: DiagnosisResult
    public var appliedWateringAdjustment: Bool
    public var followUpDate: Date?
    public var controlPhotoData: Data?
    public var isResolved: Bool

    public init(
        id: UUID = UUID(),
        plantID: UUID,
        createdAt: Date = Date(),
        symptoms: [PlantSymptom],
        note: String? = nil,
        initialPhotoData: Data? = nil,
        result: DiagnosisResult,
        appliedWateringAdjustment: Bool = false,
        followUpDate: Date? = nil,
        controlPhotoData: Data? = nil,
        isResolved: Bool = false
    ) {
        self.id = id
        self.plantID = plantID
        self.createdAt = createdAt
        self.symptoms = symptoms
        self.note = note
        self.initialPhotoData = initialPhotoData
        self.result = result
        self.appliedWateringAdjustment = appliedWateringAdjustment
        self.followUpDate = followUpDate
        self.controlPhotoData = controlPhotoData
        self.isResolved = isResolved
    }
}

public protocol PlantDoctor: Sendable {
    func diagnose(_ request: DiagnosisRequest) async throws -> DiagnosisResult
}

public enum DiagnosisAdvisor {
    public static func dueFollowUps(
        diagnoses: [DiagnosisRecord],
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> [DiagnosisRecord] {
        let startOfToday = calendar.startOfDay(for: now)
        return diagnoses
            .filter { record in
                guard !record.isResolved, let followUpDate = record.followUpDate else { return false }
                return calendar.startOfDay(for: followUpDate) <= startOfToday
            }
            .sorted { ($0.followUpDate ?? $0.createdAt) < ($1.followUpDate ?? $1.createdAt) }
    }
}
