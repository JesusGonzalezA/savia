import Adapters
import DesignSystem
import Domain
import Features
import SwiftUI

@main
struct SaviaApp: App {
    @State private var store: GardenStore

    init() {
        let args = ProcessInfo.processInfo.arguments
        let isUITest = args.contains("UITEST_MODE")
        let isRainTest = args.contains("UITEST_RAIN_MODE")
        let isFrostTest = args.contains("UITEST_FROST_MODE")
        let forceDueFollowUp = args.contains("UITEST_DUE_FOLLOWUP")

        let repository: any GardenRepository = {
            if isUITest {
                return InMemoryGardenRepository()
            }
            return (try? SwiftDataGardenRepository.makePersistent()) ?? InMemoryGardenRepository()
        }()

        let geocoder: any LocationGeocoder = isUITest
            ? FakeLocationGeocoder()
            : AppleLocationGeocoder()
        let currentLocationProvider: any CurrentLocationProvider = isUITest
            ? FakeCurrentLocationProvider()
            : CoreLocationProvider()
        let headingProvider: any HeadingProvider = isUITest
            ? FakeHeadingProvider(degrees: 180.0)
            : CoreLocationHeadingProvider()
        let secretStore: any SecretStore = isUITest
            ? InMemorySecretStore()
            : KeychainSecretStore()
        let aiKeyValidator: any AIKeyValidator = isUITest
            ? FakeAIKeyValidator()
            : LiveAIKeyValidator()
        let plantIdentifier: any PlantIdentifier = isUITest
            ? FakePlantIdentifier()
            : PlantNetPlantIdentifier(secretStore: secretStore)
        let careGuideProvider: any CareGuideProvider = isUITest
            ? FakeCareGuideProvider()
            : GeminiCareGuideProvider(secretStore: secretStore)
        let plantDoctor: any PlantDoctor = isUITest
            ? FakePlantDoctor()
            : GeminiPlantDoctor(secretStore: secretStore)
        let weatherProvider: any WeatherProvider = {
            if isUITest {
                if isFrostTest {
                    return FakeWeatherProvider(
                        summary: DailyWeatherSummary(
                            temperatureCelsius: 4,
                            minTemperatureCelsius: -1,
                            maxTemperatureCelsius: 8,
                            expectedRainMillimetersTomorrow: 0.0,
                            evapotranspirationMillimeters: 1.0,
                            relativeHumidityPercent: 55
                        )
                    )
                }
                return FakeWeatherProvider(
                    summary: DailyWeatherSummary(
                        temperatureCelsius: isRainTest ? 12 : 18,
                        minTemperatureCelsius: isRainTest ? 8 : 12,
                        maxTemperatureCelsius: isRainTest ? 15 : 22,
                        expectedRainMillimetersTomorrow: isRainTest ? 8.0 : 0.0,
                        evapotranspirationMillimeters: isRainTest ? 1.8 : 3.0,
                        relativeHumidityPercent: isRainTest ? 82 : 52
                    )
                )
            }
            return OpenMeteoWeatherProvider()
        }()
        let notificationScheduler: any NotificationScheduler = isUITest
            ? InMemoryNotificationScheduler()
            : LocalNotificationScheduler()

        _store = State(
            initialValue: GardenStore(
                repository: repository,
                geocoder: geocoder,
                currentLocationProvider: currentLocationProvider,
                headingProvider: headingProvider,
                secretStore: secretStore,
                aiKeyValidator: aiKeyValidator,
                plantIdentifier: plantIdentifier,
                careGuideProvider: careGuideProvider,
                plantDoctor: plantDoctor,
                weatherProvider: weatherProvider,
                notificationScheduler: notificationScheduler,
                isUITestMode: isUITest,
                forceDueFollowUp: forceDueFollowUp
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .task {
                    await store.load()
                }
        }
    }
}

struct ContentView: View {
    let store: GardenStore

    var body: some View {
        TabView {
            TodayTabView(store: store)
                .tabItem { Label("Hoy", systemImage: "drop") }
                .toolbarBackground(SaviaColor.surface, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            PlantsTabView(store: store)
                .tabItem { Label("Plantas", systemImage: "leaf") }
                .toolbarBackground(SaviaColor.surface, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            HouseTabView(store: store)
                .tabItem { Label("Casa", systemImage: "house") }
                .toolbarBackground(SaviaColor.surface, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            SettingsTabView(store: store)
                .tabItem { Label("Ajustes", systemImage: "gearshape") }
                .toolbarBackground(SaviaColor.surface, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
        }
        .tint(SaviaColor.primary)
    }
}
