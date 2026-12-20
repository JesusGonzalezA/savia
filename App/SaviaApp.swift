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
        let forceDueFollowUp = args.contains("UITEST_DUE_FOLLOWUP")

        let repository: any GardenRepository = {
            if isUITest {
                return InMemoryGardenRepository()
            }
            return (try? SwiftDataGardenRepository.makePersistent()) ?? InMemoryGardenRepository()
        }()

        let secretStore: any SecretStore = isUITest
            ? InMemorySecretStore()
            : KeychainSecretStore()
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
                return FakeWeatherProvider(
                    summary: DailyWeatherSummary(
                        temperatureCelsius: isRainTest ? 12 : 18,
                        expectedRainMillimetersTomorrow: isRainTest ? 8.0 : 0.0,
                        evapotranspirationMillimeters: isRainTest ? 1.8 : 3.0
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
                geocoder: FakeLocationGeocoder(),
                secretStore: secretStore,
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

            PlantsTabView(store: store)
                .tabItem { Label("Plantas", systemImage: "leaf") }

            HouseTabView(store: store)
                .tabItem { Label("Casa", systemImage: "house") }

            SettingsTabView(store: store)
                .tabItem { Label("Ajustes", systemImage: "gearshape") }
        }
        .tint(SaviaColor.primary)
    }
}
