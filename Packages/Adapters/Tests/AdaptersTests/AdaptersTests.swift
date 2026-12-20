import Adapters
import Domain
import Foundation
import Testing

@Suite("@REQ-104 @REQ-080 Adaptador Open-Meteo y almacén de secretos")
struct AdaptersTests {
    @Test("Open-Meteo construye la URL solo con coordenadas aproximadas (~1 km)")
    func openMeteoURLUsesRoundedCoordinatesOnly() throws {
        let location = try ApproximateLocation(
            exactLatitude: 40.41678,
            exactLongitude: -3.70379,
            zoneLabel: "Madrid"
        )
        let url = OpenMeteoWeatherProvider.makeURL(for: location)
        let absolute = url.absoluteString

        #expect(absolute.contains("latitude=40.42"))
        #expect(absolute.contains("longitude=-3.70"))
        #expect(!absolute.contains("40.41678"))
        #expect(!absolute.contains("Madrid"))
    }

    @Test("Open-Meteo decodifica previsión y devuelve caché cuando no hay conexión")
    func openMeteoParsesAndFallsBackToCacheOffline() async throws {
        let json = """
        {
          "current": { "temperature_2m": 12.5 },
          "daily": {
            "precipitation_sum": [0.0, 8.4],
            "et0_fao_evapotranspiration": [2.3, 1.9]
          }
        }
        """
        let stub = StubHTTPClient(responses: [
            .success((Data(json.utf8), 200)),
            .failure(URLError(.notConnectedToInternet)),
        ])
        let provider = OpenMeteoWeatherProvider(client: stub)
        let madrid = try ApproximateLocation(exactLatitude: 40.41678, exactLongitude: -3.70379, zoneLabel: "Madrid")

        let first = try await provider.forecast(for: madrid)
        #expect(first.temperatureCelsius == 12.5)
        #expect(first.expectedRainMillimetersTomorrow == 8.4)
        #expect(first.evapotranspirationMillimeters == 2.3)

        // Sin conexión devuelve el último valor guardado para esa zona.
        let offline = try await provider.forecast(for: madrid)
        #expect(offline == first)
    }

    @Test("Almacén de secretos rechaza vacíos, enmascara a 4 caracteres y permite borrar")
    func secretStoreLifecycle() async throws {
        let store = InMemorySecretStore()
        await #expect(throws: SecretStoreError.emptyValue) {
            try await store.save("   ", for: .gemini)
        }

        try await store.save("sk-test-secret-c91d", for: .gemini)
        #expect(await store.maskedSuffix(for: .gemini) == "c91d")

        await store.delete(for: .gemini)
        #expect(await store.read(for: .gemini) == nil)
    }

    @Test("FakeLocationGeocoder resuelve ciudades, rechaza desconocidas y soporta modo sin conexión (@REQ-001)")
    func fakeLocationGeocoderBehavior() async throws {
        let geocoder = FakeLocationGeocoder()
        let madridMatches = try await geocoder.search(query: "Calle de Alcalá 50, Madrid")
        #expect(madridMatches.first?.displayTitle == "Madrid, España")
        #expect(madridMatches.first?.zoneLabel == "Madrid")

        await #expect(throws: LocationSearchError.notFound) {
            try await geocoder.search(query: "Xyzzy 123")
        }

        let offlineGeocoder = FakeLocationGeocoder(isOffline: true)
        await #expect(throws: LocationSearchError.offline) {
            try await offlineGeocoder.search(query: "Madrid")
        }
    }
}

private actor StubHTTPClient: HTTPClient {
    private var queue: [Result<(Data, Int), Error>]

    init(responses: [Result<(Data, Int), Error>]) {
        self.queue = responses
    }

    func data(from url: URL) async throws -> (Data, Int) {
        let next = queue.removeFirst()
        return try next.get()
    }
}
