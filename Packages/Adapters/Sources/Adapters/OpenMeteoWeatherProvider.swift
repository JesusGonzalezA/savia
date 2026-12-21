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
    public init() {}

    public func data(from url: URL) async throws -> (Data, Int) {
        let (data, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        return (data, status)
    }

    public func send(_ request: URLRequest) async throws -> (Data, Int) {
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 200
        return (data, status)
    }
}

public enum AIProviderError: Error, Sendable, Equatable {
    case missingAPIKey(SecretKey)
    case httpStatus(Int)
    case invalidResponse
    case noCandidates
}

public enum WeatherAdapterError: Error, Sendable, Equatable {
    case invalidResponse
    case httpStatus(Int)
}

/// Adaptador de clima contra Open-Meteo (@REQ-104).
/// Solo envía las coordenadas redondeadas (~1 km) de `ApproximateLocation`, nunca datos personales.
public actor OpenMeteoWeatherProvider: WeatherProvider {
    private let client: any HTTPClient
    private var cachedByZone: [ApproximateLocation: DailyWeatherSummary] = [:]

    public init(client: any HTTPClient = URLSessionHTTPClient()) {
        self.client = client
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
            return summary
        } catch {
            if let cached = cachedByZone[location] {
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
