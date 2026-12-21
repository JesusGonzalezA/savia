import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public protocol HTTPClient: Sendable {
    func data(from url: URL) async throws -> (Data, Int)
    func send(_ request: URLRequest) async throws -> (Data, Int)
}

public extension HTTPClient {
    func send(_ request: URLRequest) async throws -> (Data, Int) {
        guard let url = request.url else {
            throw URLError(.badURL)
        }
        return try await data(from: url)
    }
}

public struct URLSessionHTTPClient: HTTPClient {
    private let timeoutInterval: TimeInterval

    public init(timeoutInterval: TimeInterval = 10) {
        self.timeoutInterval = timeoutInterval
    }

    public func data(from url: URL) async throws -> (Data, Int) {
        var request = URLRequest(url: url)
        request.timeoutInterval = timeoutInterval
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        return (data, status)
    }

    public func send(_ request: URLRequest) async throws -> (Data, Int) {
        var timedRequest = request
        if timedRequest.timeoutInterval >= 60 {
            timedRequest.timeoutInterval = timeoutInterval
        }
        let (data, response) = try await URLSession.shared.data(for: timedRequest)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        return (data, status)
    }
}

public enum AIProviderService: String, Sendable, Equatable {
    case plantNet = "Pl@ntNet"
    case gemini = "Gemini"
}

public enum AIProviderError: Error, Sendable, Equatable {
    case missingAPIKey(SecretKey)
    case invalidAPIKey(AIProviderService, detail: String?)
    case quotaExceeded(AIProviderService)
    case offline(AIProviderService)
    case payloadTooLarge(AIProviderService)
    case httpStatus(AIProviderService, code: Int, detail: String?)
    case invalidResponse(AIProviderService)
    case noCandidates
}

func extractAPIErrorMessage(from data: Data) -> String? {
    guard !data.isEmpty,
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        return nil
    }
    let raw: String? = {
        if let errorObj = json["error"] as? [String: Any],
           let message = errorObj["message"] as? String {
            return message
        }
        if let message = json["message"] as? String {
            return message
        }
        if let errorStr = json["error"] as? String {
            return errorStr
        }
        return nil
    }()
    guard let raw else { return nil }
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return nil }
    return trimmed.count > 160 ? String(trimmed.prefix(157)) + "..." : trimmed
}

func isNetworkOfflineError(_ error: Error) -> Bool {
    guard let urlError = error as? URLError else { return false }
    switch urlError.code {
    case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost, .dataNotAllowed:
        return true
    default:
        return false
    }
}

func stripMarkdownJSONFences(_ text: String) -> String {
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.hasPrefix("```") else { return trimmed }
    var lines = trimmed.components(separatedBy: .newlines)
    if let first = lines.first, first.hasPrefix("```") {
        lines.removeFirst()
    }
    if let last = lines.last, last.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
        lines.removeLast()
    }
    return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
}

func mapGeminiHTTPError(status: Int, data: Data) -> AIProviderError {
    let detail = extractAPIErrorMessage(from: data)
    let rawLower = String(decoding: data, as: UTF8.self).lowercased()
    if status == 400 && (rawLower.contains("api_key_invalid") || rawLower.contains("api key not valid")) {
        return .invalidAPIKey(.gemini, detail: detail)
    }
    if status == 401 || status == 403 {
        return .invalidAPIKey(.gemini, detail: detail)
    }
    if status == 429 {
        return .quotaExceeded(.gemini)
    }
    return .httpStatus(.gemini, code: status, detail: detail)
}

func mapPlantNetHTTPError(status: Int, data: Data) -> AIProviderError {
    let detail = extractAPIErrorMessage(from: data)
    let lowerDetail = (detail ?? "").lowercased()
    if status == 401 || status == 403 {
        return .invalidAPIKey(.plantNet, detail: detail)
    }
    if status == 404 && (lowerDetail.contains("not found") || lowerDetail.contains("species")) {
        return .noCandidates
    }
    if status == 413 {
        return .payloadTooLarge(.plantNet)
    }
    if status == 429 {
        return .quotaExceeded(.plantNet)
    }
    return .httpStatus(.plantNet, code: status, detail: detail)
}

public enum WeatherAdapterError: Error, Sendable, Equatable {
    case invalidResponse
    case httpStatus(Int)
}

/// Adaptador de clima contra Open-Meteo (@REQ-104).
/// Solo envía las coordenadas redondeadas (~1 km) de `ApproximateLocation`, nunca datos personales.
public actor OpenMeteoWeatherProvider: WeatherProvider {
    private static let cacheKeyPrefix = "dev.savia.weather.cache."
    private let client: any HTTPClient
    private var cachedByZone: [ApproximateLocation: DailyWeatherSummary] = [:]

    public init(client: any HTTPClient = URLSessionHTTPClient(timeoutInterval: 8)) {
        self.client = client
    }

    /// Devuelve el último clima guardado en disco para esa zona aproximada (instantáneo en arranque).
    public static func lastPersistedSummary(for location: ApproximateLocation) -> DailyWeatherSummary? {
        let key = cacheKey(for: location)
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(DailyWeatherSummary.self, from: data)
    }

    private static func persist(_ summary: DailyWeatherSummary, for location: ApproximateLocation) {
        guard let data = try? JSONEncoder().encode(summary) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey(for: location))
    }

    private static func cacheKey(for location: ApproximateLocation) -> String {
        "\(cacheKeyPrefix)\(String(format: "%.2f_%.2f", location.latitude, location.longitude))"
    }

    public static func makeURL(for location: ApproximateLocation) -> URL {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.2f", location.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.2f", location.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m"),
            URLQueryItem(name: "daily", value: "precipitation_sum,et0_fao_evapotranspiration,temperature_2m_min,temperature_2m_max"),
            URLQueryItem(name: "forecast_days", value: "2"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        return components.url!
    }

    public func forecast(for location: ApproximateLocation) async throws -> DailyWeatherSummary {
        let url = Self.makeURL(for: location)
        do {
            let (data, status) = try await client.data(from: url)
            guard (200..<300).contains(status) else {
                throw WeatherAdapterError.httpStatus(status)
            }
            let decoded = try JSONDecoder().decode(OpenMeteoResponse.self, from: data)
            guard let rainTomorrow = decoded.daily.precipitationSum.dropFirst().first ?? decoded.daily.precipitationSum.first,
                  let et0 = decoded.daily.et0.first else {
                throw WeatherAdapterError.invalidResponse
            }
            let summary = DailyWeatherSummary(
                temperatureCelsius: decoded.current.temperature2m,
                minTemperatureCelsius: decoded.daily.temperatureMin?.first,
                maxTemperatureCelsius: decoded.daily.temperatureMax?.first,
                expectedRainMillimetersTomorrow: rainTomorrow,
                evapotranspirationMillimeters: et0,
                relativeHumidityPercent: decoded.current.relativeHumidity2m
            )
            cachedByZone[location] = summary
            Self.persist(summary, for: location)
            return summary
        } catch {
            if let cached = cachedByZone[location] ?? Self.lastPersistedSummary(for: location) {
                cachedByZone[location] = cached
                return cached
            }
            throw error
        }
    }
}

private struct OpenMeteoResponse: Decodable {
    struct Current: Decodable {
        let temperature2m: Double
        let relativeHumidity2m: Double?
        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case relativeHumidity2m = "relative_humidity_2m"
        }
    }

    struct Daily: Decodable {
        let precipitationSum: [Double]
        let et0: [Double]
        let temperatureMin: [Double]?
        let temperatureMax: [Double]?
        enum CodingKeys: String, CodingKey {
            case precipitationSum = "precipitation_sum"
            case et0 = "et0_fao_evapotranspiration"
            case temperatureMin = "temperature_2m_min"
            case temperatureMax = "temperature_2m_max"
        }
    }

    let current: Current
    let daily: Daily
}
