import Foundation

/// Feedback explícito del usuario sobre la frecuencia/cantidad de riego de una planta.
public enum WateringFeedback: String, Sendable, Equatable, Codable, CaseIterable {
    case needsMore
    case justRight
    case needsLess

    public var displayName: String {
        switch self {
        case .needsMore: "Más riego"
        case .justRight: "Perfecto"
        case .needsLess: "Menos riego"
        }
    }

    public var detail: String {
        switch self {
        case .needsMore: "Se seca antes o pide más agua"
        case .justRight: "El ritmo actual va muy bien"
        case .needsLess: "Aguanta más días o queda húmeda"
        }
    }

    public var eventKind: WateringEventKind {
        switch self {
        case .needsMore: .feedbackNeedsMore
        case .justRight: .feedbackJustRight
        case .needsLess: .feedbackNeedsLess
        }
    }
}

/// Tipo de evento registrado en el histórico de riego de una planta.
public enum WateringEventKind: String, Sendable, Equatable, Codable, CaseIterable {
    case watered
    case substrateSlightlyMoist
    case substrateWet
    case feedbackNeedsMore
    case feedbackJustRight
    case feedbackNeedsLess

    public var displayTitle: String {
        switch self {
        case .watered: "Regada"
        case .substrateSlightlyMoist: "Sustrato algo húmedo"
        case .substrateWet: "Sustrato mojado"
        case .feedbackNeedsMore: "Feedback: necesita más riego"
        case .feedbackJustRight: "Feedback: ritmo perfecto"
        case .feedbackNeedsLess: "Feedback: necesita menos riego"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .watered: "drop.fill"
        case .substrateSlightlyMoist: "humidity"
        case .substrateWet: "humidity.fill"
        case .feedbackNeedsMore: "plus.circle.fill"
        case .feedbackJustRight: "checkmark.circle.fill"
        case .feedbackNeedsLess: "minus.circle.fill"
        }
    }
}

/// Evento persistido en el histórico de riego y aprendizaje de una planta.
public struct WateringHistoryEvent: Identifiable, Sendable, Equatable, Codable {
    public let id: UUID
    public let plantID: UUID
    public let date: Date
    public let kind: WateringEventKind
    public let amountMilliliters: Int?
    public let intervalDaysUsed: Int?

    public init(
        id: UUID = UUID(),
        plantID: UUID,
        date: Date = Date(),
        kind: WateringEventKind,
        amountMilliliters: Int? = nil,
        intervalDaysUsed: Int? = nil
    ) {
        self.id = id
        self.plantID = plantID
        self.date = date
        self.kind = kind
        self.amountMilliliters = amountMilliliters
        self.intervalDaysUsed = intervalDaysUsed
    }
}

/// Resultado del modelo bayesiano de aprendizaje de riego para una planta.
public struct AdaptiveWateringAdjustment: Sendable, Equatable {
    public let intervalMultiplier: Double
    public let amountMultiplier: Double
    public let confidence: Double
    public let sampleCount: Int
    public let summaryText: String

    public init(
        intervalMultiplier: Double,
        amountMultiplier: Double,
        confidence: Double,
        sampleCount: Int,
        summaryText: String
    ) {
        self.intervalMultiplier = intervalMultiplier
        self.amountMultiplier = amountMultiplier
        self.confidence = confidence
        self.sampleCount = sampleCount
        self.summaryText = summaryText
    }

    public static let neutral = AdaptiveWateringAdjustment(
        intervalMultiplier: 1.0,
        amountMultiplier: 1.0,
        confidence: 0.0,
        sampleCount: 0,
        summaryText: "Aún aprendiendo: registra riegos o danos tu opinión para ajustar el ritmo."
    )

    public var intervalDeltaPercent: Int {
        Int(((intervalMultiplier - 1.0) * 100.0).rounded())
    }
}

/// Estimador bayesiano con regularización hacia el modelo físico (prior Normal-Normal)
/// y decaimiento exponencial por antigüedad.
/// Funciona 100% en local, sin dependencias externas ni consumo de IA, y converge con 2–4 señales.
public enum AdaptiveWateringLearner {
    private static let priorWeight: Double = 2.0
    private static let recencyDecay: Double = 0.85

    public static func estimate(from events: [WateringHistoryEvent]) -> AdaptiveWateringAdjustment {
        guard !events.isEmpty else { return .neutral }

        // Orden más reciente primero para aplicar decaimiento exponencial.
        let sorted = events.sorted { $0.date > $1.date }
        let wateredDates = sorted
            .filter { $0.kind == .watered }
            .map(\.date)

        var weightedIntervalSum = priorWeight * 1.0
        var weightedAmountSum = priorWeight * 1.0
        var totalSignalWeight = 0.0
        var effectiveSamples = 0
        var wateredIndex = 0

        for (rank, event) in sorted.prefix(24).enumerated() {
            let decay = pow(recencyDecay, Double(rank))

            switch event.kind {
            case .feedbackNeedsMore:
                let w = 1.6 * decay
                weightedIntervalSum += w * 0.78
                weightedAmountSum += w * 1.12
                totalSignalWeight += w
                effectiveSamples += 1

            case .feedbackNeedsLess:
                let w = 1.6 * decay
                weightedIntervalSum += w * 1.28
                weightedAmountSum += w * 0.90
                totalSignalWeight += w
                effectiveSamples += 1

            case .feedbackJustRight:
                let w = 1.2 * decay
                weightedIntervalSum += w * 1.0
                weightedAmountSum += w * 1.0
                totalSignalWeight += w
                effectiveSamples += 1

            case .substrateSlightlyMoist:
                let w = 1.0 * decay
                weightedIntervalSum += w * 1.18
                weightedAmountSum += w * 0.95
                totalSignalWeight += w
                effectiveSamples += 1

            case .substrateWet:
                let w = 1.3 * decay
                weightedIntervalSum += w * 1.32
                weightedAmountSum += w * 0.88
                totalSignalWeight += w
                effectiveSamples += 1

            case .watered:
                // Compara el intervalo real entre dos riegos consecutivos frente al previsto.
                if wateredIndex + 1 < wateredDates.count,
                   let expected = event.intervalDaysUsed,
                   expected > 0 {
                    let previousDate = wateredDates[wateredIndex + 1]
                    let elapsedDays = event.date.timeIntervalSince(previousDate) / 86_400.0
                    if elapsedDays >= 1.0 {
                        let ratio = min(1.5, max(0.6, elapsedDays / Double(expected)))
                        let w = 0.6 * decay
                        weightedIntervalSum += w * ratio
                        weightedAmountSum += w * 1.0
                        totalSignalWeight += w
                        effectiveSamples += 1
                    }
                }
                wateredIndex += 1
            }
        }

        guard totalSignalWeight > 0 else {
            return AdaptiveWateringAdjustment(
                intervalMultiplier: 1.0,
                amountMultiplier: 1.0,
                confidence: 0.0,
                sampleCount: sorted.count,
                summaryText: "Registrado \(sorted.count == 1 ? "1 riego" : "\(sorted.count) riegos"). Con más revisiones o feedback ajustaremos el ritmo."
            )
        }

        let denom = priorWeight + totalSignalWeight
        let rawInterval = weightedIntervalSum / denom
        let rawAmount = weightedAmountSum / denom
        let clampedInterval = min(1.50, max(0.65, rawInterval))
        let clampedAmount = min(1.30, max(0.75, rawAmount))
        let confidence = min(1.0, totalSignalWeight / (priorWeight + totalSignalWeight))

        let deltaPct = Int(((clampedInterval - 1.0) * 100.0).rounded())
        let summary: String
        if deltaPct >= 5 {
            summary = "Ajustado +\(deltaPct)% más espaciado según \(effectiveSamples) \(effectiveSamples == 1 ? "señal" : "señales") de tu histórico."
        } else if deltaPct <= -5 {
            summary = "Ajustado \(deltaPct)% más frecuente según \(effectiveSamples) \(effectiveSamples == 1 ? "señal" : "señales") de tu histórico."
        } else {
            summary = "Ritmo confirmado según \(effectiveSamples) \(effectiveSamples == 1 ? "señal" : "señales") de tu histórico."
        }

        return AdaptiveWateringAdjustment(
            intervalMultiplier: clampedInterval,
            amountMultiplier: clampedAmount,
            confidence: confidence,
            sampleCount: effectiveSamples,
            summaryText: summary
        )
    }
}
