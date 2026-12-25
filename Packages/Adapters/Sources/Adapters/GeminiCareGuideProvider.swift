import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum GeminiConfig {
    public static let defaultModel = "gemini-2.5-flash"
    /// Cadena de modelos en orden de preferencia para sortear picos 503/429 de alta demanda.
    public static let fallbackModels: [String] = [
        "gemini-2.5-flash",
        "gemini-2.5-flash-lite",
        "gemini-flash-latest",
    ]
}

enum GeminiRequestExecutor {
    static func sendWithFallback(
        models: [String] = GeminiConfig.fallbackModels,
        client: any HTTPClient,
        buildRequest: (String) throws -> URLRequest
    ) async throws -> Data {
        var lastError: Error = AIProviderError.invalidResponse(.gemini)

        for model in models {
            var request = try buildRequest(model)
            request.timeoutInterval = 25

            let data: Data
            let status: Int
            do {
                (data, status) = try await client.send(request)
            } catch {
                if isNetworkOfflineError(error) {
                    throw AIProviderError.offline(.gemini)
                }
                lastError = error
                continue
            }

            if (200..<300).contains(status) {
                return data
            }

            let mappedError = mapGeminiHTTPError(status: status, data: data)
            if status == 401 || status == 403 {
                throw mappedError
            }
            lastError = mappedError

            // Reintenta con el siguiente modelo ante saturación temporal (503/429/5xx) o modelo no disponible (404)
            let isRetryable = status == 503 || status == 429 || status == 404 || (500..<600).contains(status)
            if !isRetryable {
                throw mappedError
            }
        }

        throw lastError
    }
}

/// Adaptador real de fichas de cuidados contra Gemini (@REQ-045, @REQ-052).
/// Envía únicamente el nombre científico de la especie (nunca fotos, ubicación ni apodo).
/// Cachea resultados en memoria por especie normalizada para compartir fichas y funcionar offline.
public actor GeminiCareGuideProvider: CareGuideProvider {
    private let secretStore: any SecretStore
    private let client: any HTTPClient
    private var cache: [String: CareGuide] = [:]

    public init(
        secretStore: any SecretStore,
        client: any HTTPClient = URLSessionHTTPClient()
    ) {
        self.secretStore = secretStore
        self.client = client
    }

    public func careGuide(forScientificName scientificName: String) async throws -> CareGuide {
        let cleaned = scientificName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cacheKey = cleaned.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)

        if let cached = cache[cacheKey] {
            return cached
        }

        guard let apiKey = await secretStore.read(for: .gemini), !apiKey.isEmpty else {
            throw AIProviderError.missingAPIKey(.gemini)
        }

        let data = try await GeminiRequestExecutor.sendWithFallback(client: client) { model in
            try Self.makeRequest(scientificName: cleaned, apiKey: apiKey, model: model)
        }

        let envelope: GeminiResponse
        do {
            envelope = try JSONDecoder().decode(GeminiResponse.self, from: data)
        } catch {
            throw AIProviderError.invalidResponse(.gemini)
        }
        guard let rawText = envelope.candidates.first?.content.parts.first?.text else {
            throw AIProviderError.invalidResponse(.gemini)
        }

        let cleanJSON = stripMarkdownJSONFences(rawText)
        let payload: CareGuidePayload
        do {
            payload = try JSONDecoder().decode(CareGuidePayload.self, from: Data(cleanJSON.utf8))
        } catch {
            throw AIProviderError.invalidResponse(.gemini)
        }
        let guide = CareGuide(
            speciesScientificName: cleaned,
            lightSummary: payload.lightSummary,
            wateringSummary: payload.wateringSummary,
            humiditySummary: payload.humiditySummary,
            temperatureSummary: payload.temperatureSummary,
            toxicToPets: payload.toxicToPets,
            source: .remoteAI
        )
        cache[cacheKey] = guide
        return guide
    }

    public static func makeRequest(
        scientificName: String,
        apiKey: String,
        model: String = GeminiConfig.defaultModel
    ) throws -> URLRequest {
        var components = URLComponents(
            string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent"
        )!
        components.queryItems = [URLQueryItem(name: "key", value: apiKey)]

        let prompt = """
        Genera una ficha breve de cuidados en español para la especie "\(scientificName)".
        Responde únicamente con JSON válido usando exactamente estas claves:
        {"lightSummary":"...","wateringSummary":"...","humiditySummary":"...","temperatureSummary":"...","toxicToPets":false}
        """

        let body = GeminiRequest(
            contents: [.init(parts: [.init(text: prompt)])],
            generationConfig: .init(responseMimeType: "application/json")
        )

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return request
    }
}

private struct GeminiRequest: Encodable {
    struct Content: Encodable {
        struct Part: Encodable {
            let text: String
        }
        let parts: [Part]
    }
    struct GenerationConfig: Encodable {
        let responseMimeType: String
    }
    let contents: [Content]
    let generationConfig: GenerationConfig
}

private struct GeminiResponse: Decodable {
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

private struct CareGuidePayload: Decodable {
    let lightSummary: String
    let wateringSummary: String
    let humiditySummary: String
    let temperatureSummary: String
    let toxicToPets: Bool
}
