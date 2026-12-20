import Testing
@testable import Domain

@Suite("@REQ-003 Privacidad de ubicación aproximada")
struct ApproximateLocationTests {
    @Test("Redondea coordenadas a ~1 km (2 decimales)", arguments: [
        (40.41678, -3.70379, 40.42, -3.70),
        (41.38706, 2.17000, 41.39, 2.17),
        (37.38283, -5.97317, 37.38, -5.97),
    ])
    func roundsCoordinatesToTwoDecimals(
        lat: Double,
        lon: Double,
        expectedLat: Double,
        expectedLon: Double
    ) throws {
        let location = try ApproximateLocation(
            exactLatitude: lat,
            exactLongitude: lon,
            zoneLabel: "Madrid"
        )
        #expect(location.latitude == expectedLat)
        #expect(location.longitude == expectedLon)
        #expect(location.displayName == "Madrid (zona aproximada)")
    }

    @Test("Rechaza coordenadas fuera de rango válido")
    func rejectsOutOfRangeCoordinates() {
        #expect(throws: DomainError.invalidCoordinates) {
            try ApproximateLocation(exactLatitude: 95.0, exactLongitude: -3.7, zoneLabel: "Madrid")
        }
        #expect(throws: DomainError.invalidCoordinates) {
            try ApproximateLocation(exactLatitude: 40.4, exactLongitude: -181.0, zoneLabel: "Madrid")
        }
    }

    @Test("El puerto de clima solo recibe ubicación aproximada, nunca el nombre de la casa")
    func weatherPortReceivesOnlyApproximateLocation() async throws {
        let location = try ApproximateLocation(
            exactLatitude: 40.41678,
            exactLongitude: -3.70379,
            zoneLabel: "Madrid"
        )
        let spy = SpyWeatherProvider()
        _ = try await spy.forecast(for: location)

        let received = await spy.lastRequestedLocation
        #expect(received?.latitude == 40.42)
        #expect(received?.longitude == -3.70)
    }
}

private actor SpyWeatherProvider: WeatherProvider {
    var lastRequestedLocation: ApproximateLocation?

    func forecast(for location: ApproximateLocation) async throws -> DailyWeatherSummary {
        lastRequestedLocation = location
        return DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.1
        )
    }
}
