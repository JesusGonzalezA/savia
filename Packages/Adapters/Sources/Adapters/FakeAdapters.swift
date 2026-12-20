import Domain
import Foundation

/// Adaptadores falsos deterministas para tests E2E y desarrollo sin red ni API keys.
public struct FakePlantIdentifier: PlantIdentifier {
    public let result: IdentificationResult

    public init(result: IdentificationResult? = nil) {
        if let result {
            self.result = result
        } else {
            let monstera = try! Species(scientificName: "Monstera deliciosa", commonName: "Costilla de Adán")
            let potus = try! Species(scientificName: "Epipremnum aureum", commonName: "Potus")
            self.result = IdentificationResult(
                candidates: [
                    IdentificationCandidate(species: monstera, confidence: 0.92),
                    IdentificationCandidate(species: potus, confidence: 0.05),
                ],
                providerName: "Pl@ntNet (simulado)"
            )
        }
    }

    public func identify(photo: SanitizedPhoto) async throws -> IdentificationResult {
        result
    }
}

public struct FakeCareGuideProvider: CareGuideProvider {
    public init() {}

    public func careGuide(forScientificName scientificName: String) async throws -> CareGuide {
        CareGuide(
            speciesScientificName: scientificName,
            lightSummary: "Luz indirecta brillante",
            wateringSummary: "Cada 7–9 días en invierno",
            humiditySummary: "60 % ideal",
            temperatureSummary: "18–27 °C",
            toxicToPets: scientificName.lowercased().contains("monstera")
        )
    }
}
