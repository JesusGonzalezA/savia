import Adapters
import DesignSystem
import Domain
import Features
import SwiftUI

@main
struct SaviaApp: App {
    @State private var store: GardenStore

    init() {
        let isUITest = ProcessInfo.processInfo.arguments.contains("UITEST_MODE")
        let secretStore: any SecretStore = isUITest
            ? InMemorySecretStore()
            : KeychainSecretStore()
        let plantIdentifier: any PlantIdentifier = isUITest
            ? FakePlantIdentifier()
            : PlantNetPlantIdentifier(secretStore: secretStore)
        let careGuideProvider: any CareGuideProvider = isUITest
            ? FakeCareGuideProvider()
            : GeminiCareGuideProvider(secretStore: secretStore)

        _store = State(
            initialValue: GardenStore(
                repository: InMemoryGardenRepository(),
                geocoder: FakeLocationGeocoder(),
                secretStore: secretStore,
                plantIdentifier: plantIdentifier,
                careGuideProvider: careGuideProvider,
                isUITestMode: isUITest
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
            NavigationStack {
                ScrollView {
                    SaviaEmptyState(
                        icon: "leaf",
                        title: "Bienvenido a Savia",
                        message: "Empieza registrando tu casa para recibir consejos de riego adaptados a tu clima."
                    )
                    .padding(SaviaSpacing.lg)
                }
                .background(SaviaColor.bg)
                .navigationTitle("Hoy")
            }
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
