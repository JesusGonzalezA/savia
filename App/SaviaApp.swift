import Adapters
import DesignSystem
import Domain
import Features
import SwiftUI
#if canImport(UserNotifications)
import UserNotifications
#endif

#if canImport(UserNotifications)
private final class NotificationForegroundDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationForegroundDelegate()

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}
#endif

@main
struct SaviaApp: App {
    @State private var store: GardenStore

    init() {
        let args = ProcessInfo.processInfo.arguments
        let isUITest = args.contains("UITEST_MODE")
        #if canImport(UserNotifications)
        if !isUITest {
            UNUserNotificationCenter.current().delegate = NotificationForegroundDelegate.shared
        }
        #endif
        let isRainTest = args.contains("UITEST_RAIN_MODE")
        let isFrostTest = args.contains("UITEST_FROST_MODE")
        let forceDueFollowUp = args.contains("UITEST_DUE_FOLLOWUP")

        let repository: any GardenRepository = {
            if isUITest {
                return InMemoryGardenRepository()
            }
            return LazyPersistentGardenRepository()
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
    @State private var selectedTab: String = ProcessInfo.processInfo.environment["SAVIA_INITIAL_TAB"] ?? "hoy"

    private let wheelItems: [SaviaWheelTabItem] = [
        SaviaWheelTabItem(id: "hoy", title: "Hoy", icon: "drop", selectedIcon: "drop.fill"),
        SaviaWheelTabItem(id: "jardin", title: "Jardín", icon: "leaf", selectedIcon: "leaf.fill"),
        SaviaWheelTabItem(id: "escaner", title: "Escáner", icon: "camera.viewfinder", selectedIcon: "viewfinder.circle.fill"),
        SaviaWheelTabItem(id: "ajustes", title: "Ajustes", icon: "gearshape", selectedIcon: "gearshape.fill"),
    ]

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayTabView(store: store, isActive: selectedTab == "hoy")
                .tag("hoy")

            GardenTabView(store: store)
                .tag("jardin")

            ScannerTabView(store: store)
                .tag("escaner")

            SettingsTabView(store: store)
                .tag("ajustes")
        }
        #if os(iOS)
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea(edges: .top)
        #endif
        .safeAreaInset(edge: .bottom, spacing: 0) {
            SaviaWheelDock(items: wheelItems, selectedID: $selectedTab)
        }
        .background((selectedTab == "hoy" ? SaviaColor.soilBase : SaviaColor.bg).ignoresSafeArea())
        .tint(SaviaColor.primary)
    }
}
