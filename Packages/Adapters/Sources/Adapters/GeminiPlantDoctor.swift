import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Adaptador real de diagnóstico de plantas contra Gemini (@REQ-120).
/// Envía únicamente especie, síntomas, nota opcional y 1–3 fotos limpias (`SanitizedPhoto`).
/// Nunca envía ubicación, dirección, nombre de casa ni estancia.
public struct GeminiPlantDoctor: PlantDoctor {
    private let secretStore: any SecretStore
    private let client: any HTTPClient

    public init(
        secretStore: any SecretStore,
        client: any HTTPClient = URLSessionHTTPClient()
    ) {
        self.secretStore = secretStore
        self.client = client
    }

    public func diagnose(_ request: DiagnosisRequest) async throws -> DiagnosisResult {
        guard let apiKey = await secretStore.read(for: .gemini), !apiKey.isEmpty else {
            throw AIProviderError.missingAPIKey(.gemini)
        }

        let httpRequest = try Self.makeRequest(request, apiKey: apiKey)
        let data: Data
        let status: Int
        do {
            (data, status) = try await client.send(httpRequest)
        } catch {
            if isNetworkOfflineError(error) {
                throw AIProviderError.offline(.gemini)
            }
            throw error
        }

        guard (200..<300).contains(status) else {
            throw mapGeminiHTTPError(status: status, data: data)
        }

        let envelope: GeminiDoctorResponse
        do {
            envelope = try JSONDecoder().decode(GeminiDoctorResponse.self, from: data)
        } catch {
            throw AIProviderError.invalidResponse(.gemini)
        }
        guard let rawText = envelope.candidates.first?.content.parts.first?.text else {
            throw AIProviderError.invalidResponse(.gemini)
        }

        let cleanJSON = stripMarkdownJSONFences(rawText)
        let payload: DiagnosisPayload
        do {
            payload = try JSONDecoder().decode(DiagnosisPayload.self, from: Data(cleanJSON.utf8))
        } catch {
            throw AIProviderError.invalidResponse(.gemini)
        }
        let severity = DiagnosisSeverity(rawValue: payload.severity.lowercased()) ?? .medium
        return DiagnosisResult(
            primaryHypothesis: payload.primaryHypothesis,
            confidence: payload.confidence,
            severity: severity,
            ruledOutCauses: payload.ruledOutCauses ?? [],
            observations: payload.observations ?? [],
            actionSteps: payload.actionSteps,
            suggestedIntervalDays: payload.suggestedIntervalDays,
            suggestedFollowUpDays: payload.suggestedFollowUpDays ?? 5
        )
    }

    public static func makeRequest(_ request: DiagnosisRequest, apiKey: String) throws -> URLRequest {
        var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(GeminiConfig.defaultModel):generateContent"
        )!
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]

        let symptomsText = request.symptoms.map(\.title).joined(separator: ", ")
        let noteLine = request.note.map { "Nota del usuario: \($0)" } ?? "Sin nota adicional."
        let prompt = """
        Analiza el estado de la planta "\(request.speciesScientificName)".
        Síntomas observados: \(symptomsText).
        \(noteLine)
        Responde únicamente con JSON válido usando exactamente estas claves:
        {"primaryHypothesis":"...","confidence":0.85,"severity":"low|medium|high","ruledOutCauses":["..."],"observations":["..."],"actionSteps":["..."],"suggestedIntervalDays":10,"suggestedFollowUpDays":5}
        Usa suggestedIntervalDays como null si no conviene ajustar el riego.
        """

        var parts: [GeminiDoctorRequest.Part] = [.text(prompt)]
        for photo in request.photos {
            parts.append(.inlineJPEG(photo.data.base64EncodedString()))
        }

        let body = GeminiDoctorRequest(
            contents: [.init(parts: parts)],
            generationConfig: .init(responseMimeType: "application/json")
        )

        var urlRequest = URLRequest(url: components.url!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(body)
        return urlRequest
    }
}

private struct GeminiDoctorRequest: Encodable {
    struct Content: Encodable {
        let parts: [Part]
    }
    struct GenerationConfig: Encodable {
        let responseMimeType: String
    }
    struct InlineData: Encodable {
        let mimeType: String
        let data: String
    }
    enum Part: Encodable {
        case text(String)
        case inlineJPEG(String)

        enum CodingKeys: String, CodingKey {
            case text
            case inlineData
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .text(let string):
                try container.encode(string, forKey: .text)
            case .inlineJPEG(let base64):
                try container.encode(InlineData(mimeType: "image/jpeg", data: base64), forKey: .inlineData)
            }
        }
    }

    let contents: [Content]
    let generationConfig: GenerationConfig
}

private struct GeminiDoctorResponse: Decodable {
    struct Candidate: Decodable {
        struct Content: Decodable {
            struct Part: Decodable {
                let text: String?
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]
}

private struct DiagnosisPayload: Decodable {
    let primaryHypothesis: String
    let confidence: Double
    let severity: String
    let ruledOutCauses: [String]?
    let observations: [String]?
    let actionSteps: [String]
    let suggestedIntervalDays: Int?
    let suggestedFollowUpDays: Int?
}
