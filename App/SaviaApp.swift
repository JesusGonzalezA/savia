import DesignSystem
import Domain
import SwiftUI

@main
struct SaviaApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    SaviaEmptyState(
                        icon: "leaf",
                        title: "Bienvenido a Savia",
                        message: "Empieza registrando tu casa para recibir consejos de riego adaptados a tu clima."
                    )
                    .padding(SaviaSpacing.md)
                }
                .background(SaviaColor.bg)
                .navigationTitle("Hoy")
            }
            .tabItem { Label("Hoy", systemImage: "drop") }

            NavigationStack {
                SaviaEmptyState(
                    icon: "camera",
                    title: "Aún no tienes plantas",
                    message: "Haz una foto para identificar tu primera planta y crear su ficha de cuidados."
                )
                .padding(SaviaSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SaviaColor.bg)
                .navigationTitle("Plantas")
            }
            .tabItem { Label("Plantas", systemImage: "leaf") }

            NavigationStack {
                SaviaEmptyState(
                    icon: "house",
                    title: "Registra tu casa",
                    message: "Guardamos solo tu zona aproximada (~1 km), nunca tu dirección exacta."
                )
                .padding(SaviaSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SaviaColor.bg)
                .navigationTitle("Casa")
            }
            .tabItem { Label("Casa", systemImage: "house") }

            NavigationStack {
                SaviaEmptyState(
                    icon: "key",
                    title: "Claves de IA",
                    message: "Guarda tus claves de Pl@ntNet y Gemini de forma cifrada en el Llavero de tu iPhone."
                )
                .padding(SaviaSpacing.md)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(SaviaColor.bg)
                .navigationTitle("Ajustes")
            }
            .tabItem { Label("Ajustes", systemImage: "gearshape") }
        }
        .tint(SaviaColor.primary)
    }
}
