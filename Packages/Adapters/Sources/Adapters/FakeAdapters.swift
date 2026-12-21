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

/// Geocodificador determinista para desarrollo local y tests E2E sin red (@REQ-001).
public struct FakeLocationGeocoder: LocationGeocoder {
    public let isOffline: Bool

    private static let catalog: [LocationSearchResult] = [
        LocationSearchResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            displayTitle: "Madrid, España",
            zoneLabel: "Madrid",
            latitude: 40.41678,
            longitude: -3.70379
        ),
        LocationSearchResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
            displayTitle: "Valencia, España",
            zoneLabel: "Valencia",
            latitude: 39.46991,
            longitude: -0.37629
        ),
        LocationSearchResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
            displayTitle: "Barcelona, España",
            zoneLabel: "Barcelona",
            latitude: 41.38706,
            longitude: 2.17000
        ),
        LocationSearchResult(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
            displayTitle: "Sevilla, España",
            zoneLabel: "Sevilla",
            latitude: 37.38283,
            longitude: -5.97317
        ),
    ]

    public init(isOffline: Bool = false) {
        self.isOffline = isOffline
    }

    public func search(query: String) async throws -> [LocationSearchResult] {
        if isOffline {
            throw LocationSearchError.offline
        }
        let normalized = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
        guard !normalized.isEmpty else {
            throw LocationSearchError.notFound
        }
        let matches = Self.catalog.filter { item in
            let city = item.zoneLabel.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            let title = item.displayTitle.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            return normalized.contains(city) || title.contains(normalized)
        }
        guard !matches.isEmpty else {
            throw LocationSearchError.notFound
        }
        return matches
    }
}

/// Proveedor de clima falso determinista para desarrollo y tests E2E.
public struct FakeWeatherProvider: WeatherProvider {
    public let summary: DailyWeatherSummary

    public init(
        summary: DailyWeatherSummary = DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.5
        )
    ) {
        self.summary = summary
    }

    public func forecast(for location: ApproximateLocation) async throws -> DailyWeatherSummary {
        summary
    }
}

/// Doctor de plantas falso determinista para desarrollo y tests E2E (@REQ-120, @REQ-121).
public struct FakePlantDoctor: PlantDoctor {
    public init() {}

    public func diagnose(_ request: DiagnosisRequest) async throws -> DiagnosisResult {
        if request.symptoms.contains(.pests) {
            return DiagnosisResult(
                primaryHypothesis: "Posible araña roja o cochinilla",
                confidence: 0.82,
                severity: .medium,
                ruledOutCauses: ["Exceso de riego", "Falta de abono"],
                observations: ["Restos o telarañas en el envés de las hojas"],
                actionSteps: [
                    "Aísla la planta de otras cercanas durante unos días.",
                    "Limpia el envés de las hojas con un paño húmedo y jabón potásico.",
                    "Revisa la evolución en 5 días."
                ],
                suggestedIntervalDays: nil,
                suggestedFollowUpDays: 5
            )
        }
        return DiagnosisResult(
            primaryHypothesis: "Probable exceso de riego",
            confidence: 0.86,
            severity: .medium,
            ruledOutCauses: ["Plaga de araña roja", "Quemadura solar"],
            observations: [
                "Hojas inferiores amarillentas sin firmeza",
                "Posible sustrato húmedo durante varios días"
            ],
            actionSteps: [
                "No riegues hasta que los 5 cm superiores estén secos.",
                "Comprueba que el plato no retiene agua y que la maceta drena bien.",
                "Retira las hojas completamente amarillas con tijeras limpias."
            ],
            suggestedIntervalDays: 10,
            suggestedFollowUpDays: 5
        )
    }
}

/// Proveedor de ubicación actual falso para simulador y tests E2E.
public struct FakeCurrentLocationProvider: CurrentLocationProvider {
    public let simulatedDenied: Bool

    public init(simulatedDenied: Bool = false) {
        self.simulatedDenied = simulatedDenied
    }

    public func requestApproximateLocation() async throws -> ApproximateLocation {
        if simulatedDenied {
            throw CurrentLocationError.permissionDenied
        }
        return try ApproximateLocation(
            exactLatitude: 40.41678,
            exactLongitude: -3.70379,
            zoneLabel: "Madrid"
        )
    }
}

/// Proveedor de brújula determinista para simulador y tests E2E (@REQ-020).
public struct FakeHeadingProvider: HeadingProvider {
    public let degrees: Double
    public let shouldFail: Bool

    public init(degrees: Double = 180.0, shouldFail: Bool = false) {
        self.degrees = degrees
        self.shouldFail = shouldFail
    }

    public func currentHeadingDegrees() async throws -> Double {
        if shouldFail {
            throw HeadingError.unavailable
        }
        return degrees
    }
}

/// Validador de claves determinista para simulador y tests E2E (@REQ-080).
public struct FakeAIKeyValidator: AIKeyValidator {
    public init() {}

    public func validate(_ secret: String, for key: SecretKey) async throws {
        let cleaned = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw SecretStoreError.emptyValue
        }
        if cleaned.lowercased().hasPrefix("invalid") {
            let service: AIProviderService = key == .plantNet ? .plantNet : .gemini
            throw AIProviderError.invalidAPIKey(service, detail: "Clave rechazada en modo de pruebas")
        }
    }
}
