import Adapters
import Domain
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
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
        #expect(absolute.contains("relative_humidity_2m"))
        #expect(!absolute.contains("40.41678"))
        #expect(!absolute.contains("Madrid"))
    }

    @Test("Open-Meteo decodifica previsión y devuelve caché cuando no hay conexión")
    func openMeteoParsesAndFallsBackToCacheOffline() async throws {
        let json = """
        {
          "current": { "temperature_2m": 12.5, "relative_humidity_2m": 64.0 },
          "daily": {
            "precipitation_sum": [0.0, 8.4],
            "et0_fao_evapotranspiration": [2.3, 1.9],
            "temperature_2m_min": [-1.2, 0.5],
            "temperature_2m_max": [8.7, 9.1]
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
        #expect(first.relativeHumidityPercent == 64.0)
        #expect(first.minTemperatureCelsius == -1.2)
        #expect(first.maxTemperatureCelsius == 8.7)
        #expect(first.expectedRainMillimetersTomorrow == 8.4)
        #expect(first.evapotranspirationMillimeters == 2.3)

        // Sin conexión devuelve el último valor guardado para esa zona.
        let offline = try await provider.forecast(for: madrid)
        #expect(offline == first)
    }

    @Test("FakeHeadingProvider devuelve grados configurados o error si no está disponible (@REQ-020)")
    func fakeHeadingProviderBehavior() async throws {
        let southProvider = FakeHeadingProvider(degrees: 180.0)
        let heading = try await southProvider.currentHeadingDegrees()
        #expect(Orientation.fromHeadingDegrees(heading) == .south)

        let failing = FakeHeadingProvider(shouldFail: true)
        await #expect(throws: HeadingError.unavailable) {
            try await failing.currentHeadingDegrees()
        }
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

    @Test("PlantNet exige clave, envía solo la foto limpia y decodifica candidatas (@REQ-041 @REQ-052)")
    func plantNetIdentifierBehaviorAndPrivacy() async throws {
        let secrets = InMemorySecretStore()
        let rawJPEG = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        let sanitized = try JPEGMetadataStripper().stripMetadata(from: rawJPEG)

        let missingProvider = PlantNetPlantIdentifier(secretStore: secrets, client: StubHTTPClient(responses: []))
        await #expect(throws: AIProviderError.missingAPIKey(.plantNet)) {
            try await missingProvider.identify(photo: sanitized)
        }

        try await secrets.save("test-plantnet-key", for: .plantNet)
        let responseJSON = """
        {
          "results": [
            {
              "score": 0.92,
              "species": {
                "scientificNameWithoutAuthor": "Monstera deliciosa",
                "commonNames": ["Costilla de Adán"]
              }
            },
            {
              "score": 0.05,
              "species": {
                "scientificNameWithoutAuthor": "Epipremnum aureum",
                "commonNames": ["Potus"]
              }
            }
          ]
        }
        """
        let spy = StubHTTPClient(responses: [.success((Data(responseJSON.utf8), 200))])
        let provider = PlantNetPlantIdentifier(secretStore: secrets, client: spy)

        let result = try await provider.identify(photo: sanitized)
        #expect(result.providerName == "Pl@ntNet")
        #expect(result.candidates.first?.species.scientificName == "Monstera deliciosa")
        #expect(result.candidates.first?.confidencePercent == 92)

        let sentRequest = try #require(await spy.lastRequest)
        let bodyText = String(decoding: sentRequest.httpBody ?? Data(), as: UTF8.self)
        #expect(bodyText.contains("name=\"images\""))
        #expect(!bodyText.contains("Madrid"))
        #expect(!bodyText.contains("Mi piso"))
    }

    @Test("LiveAIKeyValidator valida claves de Pl@ntNet y Gemini y mapea errores concretos (@REQ-080)")
    func liveAIKeyValidatorBehavior() async throws {
        let validClient = StubHTTPClient(responses: [
            .success((Data("{}".utf8), 200)),
            .success((Data("{}".utf8), 200)),
        ])
        let valid = LiveAIKeyValidator(client: validClient)
        try await valid.validate("good-pn", for: .plantNet)
        try await valid.validate("good-gm", for: .gemini)

        let invalidClient = StubHTTPClient(responses: [
            .success((Data(#"{"message":"Invalid API key"}"#.utf8), 401)),
            .success((Data(#"{"error":{"message":"API key not valid. Please pass a valid API key.","status":"INVALID_ARGUMENT"}}"#.utf8), 400)),
            .success((Data("{}".utf8), 429)),
            .failure(URLError(.notConnectedToInternet)),
        ])
        let invalid = LiveAIKeyValidator(client: invalidClient)
        await #expect(throws: AIProviderError.invalidAPIKey(.plantNet, detail: "Invalid API key")) {
            try await invalid.validate("bad", for: .plantNet)
        }
        await #expect(throws: AIProviderError.invalidAPIKey(.gemini, detail: "API key not valid. Please pass a valid API key.")) {
            try await invalid.validate("bad", for: .gemini)
        }
        await #expect(throws: AIProviderError.quotaExceeded(.plantNet)) {
            try await invalid.validate("limited", for: .plantNet)
        }
        await #expect(throws: AIProviderError.offline(.gemini)) {
            try await invalid.validate("offline", for: .gemini)
        }

        // Verifica que todas las URLs de Gemini usan el alias gemini-flash-latest.
        let valURL = LiveAIKeyValidator.makeValidationURL(for: .gemini, apiKey: "k")
        let guideReq = try GeminiCareGuideProvider.makeRequest(scientificName: "Monstera deliciosa", apiKey: "k")
        let samplePhoto = try JPEGMetadataStripper().stripMetadata(from: Data([0xFF, 0xD8, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9]))
        let docReq = try GeminiPlantDoctor.makeRequest(
            DiagnosisRequest(speciesScientificName: "Monstera deliciosa", symptoms: [.yellowLeaves], photos: [samplePhoto]),
            apiKey: "k"
        )
        #expect(valURL.absoluteString.contains(GeminiConfig.defaultModel))
        #expect(guideReq.url?.absoluteString.contains(GeminiConfig.defaultModel) == true)
        #expect(docReq.url?.absoluteString.contains(GeminiConfig.defaultModel) == true)
    }

    @Test("PlantNet mapea 401/404/413/429 a errores específicos (@REQ-043)")
    func plantNetErrorMapping() async throws {
        let secrets = InMemorySecretStore()
        try await secrets.save("key", for: .plantNet)
        let rawJPEG = Data([0xFF, 0xD8, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        let sanitized = try JPEGMetadataStripper().stripMetadata(from: rawJPEG)

        let spy = StubHTTPClient(responses: [
            .success((Data(#"{"message":"Species not found"}"#.utf8), 404)),
            .success((Data("{}".utf8), 413)),
            .success((Data("{}".utf8), 429)),
            .success((Data(#"{"message":"Forbidden"}"#.utf8), 403)),
        ])
        let provider = PlantNetPlantIdentifier(secretStore: secrets, client: spy)

        await #expect(throws: AIProviderError.noCandidates) {
            try await provider.identify(photo: sanitized)
        }
        await #expect(throws: AIProviderError.payloadTooLarge(.plantNet)) {
            try await provider.identify(photo: sanitized)
        }
        await #expect(throws: AIProviderError.quotaExceeded(.plantNet)) {
            try await provider.identify(photo: sanitized)
        }
        await #expect(throws: AIProviderError.invalidAPIKey(.plantNet, detail: "Forbidden")) {
            try await provider.identify(photo: sanitized)
        }
    }

    @Test("Gemini exige clave, limpia bloques markdown JSON y reutiliza caché (@REQ-045 @REQ-052)")
    func geminiCareGuidePrivacyAndCaching() async throws {
        let secrets = InMemorySecretStore()
        let unconfigured = GeminiCareGuideProvider(secretStore: secrets, client: StubHTTPClient(responses: []))
        await #expect(throws: AIProviderError.missingAPIKey(.gemini)) {
            try await unconfigured.careGuide(forScientificName: "Monstera deliciosa")
        }

        try await secrets.save("test-gemini-key", for: .gemini)
        let fencedGuideJSON = """
        ```json
        {
          "lightSummary": "Mucha luz sin sol directo",
          "wateringSummary": "Cuando los primeros 3 cm estén secos",
          "humiditySummary": "Húmeda",
          "temperatureSummary": "18-27 °C",
          "toxicToPets": true
        }
        ```
        """
        let geminiEnvelope = """
        {
          "candidates": [{
            "content": {
              "parts": [{ "text": \(String(data: try JSONEncoder().encode(fencedGuideJSON), encoding: .utf8)!) }]
            }
          }]
        }
        """
        let spy = StubHTTPClient(responses: [.success((Data(geminiEnvelope.utf8), 200))])
        let provider = GeminiCareGuideProvider(secretStore: secrets, client: spy)

        let first = try await provider.careGuide(forScientificName: "Monstera deliciosa")
        #expect(first.toxicToPets == true)
        #expect(first.source == .remoteAI)
        #expect(first.lightSummary == "Mucha luz sin sol directo")

        // Segunda llamada con otra capitalización debe usar caché (sin nueva llamada HTTP).
        let second = try await provider.careGuide(forScientificName: "monstera deliciosa")
        #expect(second == first)
        #expect(await spy.requestCount == 1)

        let sentBody = String(decoding: (await spy.lastRequest)?.httpBody ?? Data(), as: UTF8.self)
        #expect(sentBody.contains("Monstera deliciosa"))
        #expect(!sentBody.contains("Madrid"))
        #expect(!sentBody.contains("Monsti"))
    }

    @Test("Notificaciones locales programan un solo aviso con pendientes y cancelan con 0 (@REQ-103)")
    func notificationSchedulerLifecycle() async {
        let scheduler = InMemoryNotificationScheduler()
        let status = await scheduler.updateSettings(
            DailyReminderSettings(isEnabled: true, hour: 9, minute: 0),
            pendingTodayCount: 3
        )
        #expect(status == .authorized)
        #expect(await scheduler.scheduledCount == 1)
        #expect(await scheduler.scheduledBody == "Tienes 3 plantas por regar hoy")

        await scheduler.syncPendingCount(0)
        #expect(await scheduler.scheduledCount == 0)

        await scheduler.syncPendingCount(1)
        #expect(await scheduler.scheduledBody == "Tienes 1 planta por regar hoy")

        _ = await scheduler.updateSettings(
            DailyReminderSettings(isEnabled: false, hour: 9, minute: 0),
            pendingTodayCount: 2
        )
        #expect(await scheduler.scheduledCount == 0)

        let deniedScheduler = InMemoryNotificationScheduler(simulatedDenied: true)
        let deniedStatus = await deniedScheduler.updateSettings(
            DailyReminderSettings(isEnabled: true, hour: 9, minute: 0),
            pendingTodayCount: 2
        )
        #expect(deniedStatus == .denied)
        #expect(await deniedScheduler.scheduledCount == 0)
    }

    @Test("GeminiPlantDoctor exige clave, envía solo especie/síntomas/fotos limpias y parsea JSON (@REQ-120)")
    func geminiPlantDoctorPrivacyAndParsing() async throws {
        let secrets = InMemorySecretStore()
        let rawJPEG = Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        let sanitized = try JPEGMetadataStripper().stripMetadata(from: rawJPEG)
        let req = try DiagnosisRequest(
            speciesScientificName: "Monstera deliciosa",
            symptoms: [.yellowLeaves],
            note: "Hace 4 días",
            photos: [sanitized]
        )

        let unconfigured = GeminiPlantDoctor(secretStore: secrets, client: StubHTTPClient(responses: []))
        await #expect(throws: AIProviderError.missingAPIKey(.gemini)) {
            try await unconfigured.diagnose(req)
        }

        try await secrets.save("test-gemini-key", for: .gemini)
        let diagJSON = """
        {
          "primaryHypothesis": "Probable exceso de riego",
          "confidence": 0.86,
          "severity": "medium",
          "ruledOutCauses": ["Araña roja"],
          "observations": ["Hojas amarillas"],
          "actionSteps": ["Espaciar riego"],
          "suggestedIntervalDays": 10,
          "suggestedFollowUpDays": 5
        }
        """
        let envelope = """
        {
          "candidates": [{
            "content": {
              "parts": [{ "text": \(String(data: try JSONEncoder().encode(diagJSON), encoding: .utf8)!) }]
            }
          }]
        }
        """
        let spy = StubHTTPClient(responses: [.success((Data(envelope.utf8), 200))])
        let doctor = GeminiPlantDoctor(secretStore: secrets, client: spy)

        let result = try await doctor.diagnose(req)
        #expect(result.primaryHypothesis == "Probable exceso de riego")
        #expect(result.confidencePercent == 86)
        #expect(result.suggestedIntervalDays == 10)
        #expect(result.suggestedFollowUpDays == 5)

        let sentBody = String(decoding: (await spy.lastRequest)?.httpBody ?? Data(), as: UTF8.self)
        #expect(sentBody.contains("Monstera deliciosa"))
        #expect(sentBody.contains("Hojas amarillas"))
        #expect(!sentBody.contains("Madrid"))
        #expect(!sentBody.contains("Mi piso"))
    }

    @Test("Gemini cambia automáticamente al modelo alternativo ante saturación HTTP 503 (@REQ-045)")
    func geminiFallsBackOnHighDemand503() async throws {
        let secrets = InMemorySecretStore()
        try await secrets.save("AIzaSy-test-key", for: .gemini)

        let overloadedBody = Data("""
        {"error":{"code":503,"message":"This model is currently experiencing high demand."}}
        """.utf8)
        let okBody = Data("""
        {"candidates":[{"content":{"parts":[{"text":"{\\"lightSummary\\":\\"Luz indirecta\\",\\"wateringSummary\\":\\"Cada 7 días\\",\\"humiditySummary\\":\\"Media\\",\\"temperatureSummary\\":\\"18-24 °C\\",\\"toxicToPets\\":false}"}]}}]}
        """.utf8)

        let spy = StubHTTPClient(responses: [
            .success((overloadedBody, 503)),
            .success((okBody, 200)),
        ])
        let provider = GeminiCareGuideProvider(secretStore: secrets, client: spy)
        let guide = try await provider.careGuide(forScientificName: "Pilea involucrata")

        #expect(guide.lightSummary == "Luz indirecta")
        #expect(await spy.requestCount == 2)
        let fallbackURL = (await spy.lastRequest)?.url?.absoluteString ?? ""
        #expect(fallbackURL.contains("gemini-2.5-flash-lite"))
    }

    @Test("Notificaciones programan los próximos días con riego aunque hoy haya 0 pendientes (@REQ-103)")
    func notificationsScheduleUpcomingDays() async {
        let scheduler = InMemoryNotificationScheduler()
        let status = await scheduler.updateSettings(DailyReminderSettings(isEnabled: true, hour: 9, minute: 0), pendingTodayCount: 0)
        #expect(status == .authorized)

        let tomorrow = Date().addingTimeInterval(86_400)
        let inThreeDays = Date().addingTimeInterval(86_400 * 3)
        await scheduler.syncUpcomingSchedule([
            ScheduledNotificationDay(date: tomorrow, count: 2),
            ScheduledNotificationDay(date: inThreeDays, count: 1),
        ])

        #expect(await scheduler.scheduledCount == 2)
        #expect(await scheduler.scheduledBody == "Tienes 2 plantas por regar hoy")
    }
}

private actor StubHTTPClient: HTTPClient {
    private var queue: [Result<(Data, Int), Error>]
    private(set) var lastRequest: URLRequest?
    private(set) var requestCount = 0

    init(responses: [Result<(Data, Int), Error>]) {
        self.queue = responses
    }

    func data(from url: URL) async throws -> (Data, Int) {
        requestCount += 1
        lastRequest = URLRequest(url: url)
        let next = queue.removeFirst()
        return try next.get()
    }

    func send(_ request: URLRequest) async throws -> (Data, Int) {
        requestCount += 1
        lastRequest = request
        let next = queue.removeFirst()
        return try next.get()
    }
}
