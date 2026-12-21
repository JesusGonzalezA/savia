import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol AIKeyValidator: Sendable {
    func validate(_ secret: String, for key: SecretKey) async throws
}

/// Valida claves reales de Pl@ntNet y Gemini contra endpoints ligeros de solo lectura (@REQ-080).
public struct LiveAIKeyValidator: AIKeyValidator {
    private let client: any HTTPClient

    public init(client: any HTTPClient = URLSessionHTTPClient()) {
        self.client = client
    }

    public func validate(_ secret: String, for key: SecretKey) async throws {
        let cleaned = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw SecretStoreError.emptyValue
        }

        let url = Self.makeValidationURL(for: key, apiKey: cleaned)
        let service: AIProviderService = key == .plantNet ? .plantNet : .gemini
        let data: Data
        let status: Int
        do {
            (data, status) = try await client.data(from: url)
        } catch {
            if isNetworkOfflineError(error) {
                throw AIProviderError.offline(service)
            }
            throw error
        }

        guard (200..<300).contains(status) else {
            switch key {
            case .plantNet:
                throw mapPlantNetHTTPError(status: status, data: data)
            case .gemini:
                throw mapGeminiHTTPError(status: status, data: data)
            }
        }
    }

    public static func makeValidationURL(for key: SecretKey, apiKey: String) -> URL {
        switch key {
        case .plantNet:
            var components = URLComponents(string: "https://my-api.plantnet.org/v2/quota")!
            components.queryItems = [URLQueryItem(name: "api-key", value: apiKey)]
            return components.url!
        case .gemini:
            var components = URLComponents(
                string: "https://generativelanguage.googleapis.com/v1beta/models/\(GeminiConfig.defaultModel)"
            )!
            components.queryItems = [URLQueryItem(name: "key", value: apiKey)]
            return components.url!
        }
    }
}
