import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Adaptador real de identificación contra Pl@ntNet (@REQ-041, @REQ-052).
/// Solo envía la foto previamente limpiada de metadatos (`SanitizedPhoto`), nunca ubicación, casa ni apodo.
public struct PlantNetPlantIdentifier: PlantIdentifier {
    private let secretStore: any SecretStore
    private let client: any HTTPClient

    public init(
        secretStore: any SecretStore,
        client: any HTTPClient = URLSessionHTTPClient()
    ) {
        self.secretStore = secretStore
        self.client = client
    }

    public func identify(photo: SanitizedPhoto) async throws -> IdentificationResult {
        guard let apiKey = await secretStore.read(for: .plantNet), !apiKey.isEmpty else {
            throw AIProviderError.missingAPIKey(.plantNet)
        }

        let request = Self.makeRequest(photo: photo, apiKey: apiKey)
        let data: Data
        let status: Int
        do {
            (data, status) = try await client.send(request)
        } catch {
            if isNetworkOfflineError(error) {
                throw AIProviderError.offline(.plantNet)
            }
            throw error
        }

        guard (200..<300).contains(status) else {
            throw mapPlantNetHTTPError(status: status, data: data)
        }

        let decoded: PlantNetResponse
        do {
            decoded = try JSONDecoder().decode(PlantNetResponse.self, from: data)
        } catch {
            throw AIProviderError.invalidResponse(.plantNet)
        }

        let candidates = try decoded.results.compactMap { entry -> IdentificationCandidate? in
            let species = try Species(
                scientificName: entry.species.scientificNameWithoutAuthor,
                commonName: entry.species.commonNames?.first
            )
            return IdentificationCandidate(species: species, confidence: entry.score)
        }

        guard !candidates.isEmpty else {
            throw AIProviderError.noCandidates
        }

        return IdentificationResult(candidates: candidates, providerName: "Pl@ntNet")
    }

    public static func makeRequest(
        photo: SanitizedPhoto,
        apiKey: String,
        boundary: String = "savia-\(UUID().uuidString)"
    ) -> URLRequest {
        var components = URLComponents(string: "https://my-api.plantnet.org/v2/identify/all")!
        components.queryItems = [
            URLQueryItem(name: "lang", value: "es"),
            URLQueryItem(name: "api-key", value: apiKey),
        ]

        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append(Data("--\(boundary)\r\n".utf8))
        body.append(Data("Content-Disposition: form-data; name=\"images\"; filename=\"plant.jpg\"\r\n".utf8))
        body.append(Data("Content-Type: image/jpeg\r\n\r\n".utf8))
        body.append(photo.data)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        request.httpBody = body
        return request
    }
}

private struct PlantNetResponse: Decodable {
    struct Entry: Decodable {
        let score: Double
        let species: SpeciesPayload
    }

    struct SpeciesPayload: Decodable {
        let scientificNameWithoutAuthor: String
        let commonNames: [String]?
    }

    let results: [Entry]
}
