import DesignSystem
import SwiftUI

public enum GardenSection: String, CaseIterable, Sendable {
    case plants = "Plantas"
    case house = "Casa"
}

/// Pestaña unificada "Jardín" que agrupa Plantas y Casa en un solo NavigationStack.
public struct GardenTabView: View {
    @Bindable private var store: GardenStore
    @State private var selectedSection: GardenSection
    @State private var hasUserPickedSection = false
    @State private var showingAddPlant = false

    public init(store: GardenStore, initialSection: GardenSection? = nil) {
        self.store = store
        _selectedSection = State(initialValue: initialSection ?? (store.house == nil ? .house : .plants))
        _hasUserPickedSection = State(initialValue: initialSection != nil)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: SaviaSpacing.sm) {
                    SaviaChip(
                        "Plantas",
                        icon: "leaf.fill",
                        isSelected: selectedSection == .plants
                    ) {
                        hasUserPickedSection = true
                        selectedSection = .plants
                    }
                    .accessibilityIdentifier("garden_section_plantas")
                    .accessibilityLabel("Sección Plantas")

                    SaviaChip(
                        "Casa",
                        icon: "house.fill",
                        isSelected: selectedSection == .house
                    ) {
                        hasUserPickedSection = true
                        selectedSection = .house
                    }
                    .accessibilityIdentifier("garden_section_casa")
                    .accessibilityLabel("Sección Casa")

                    Spacer()
                }
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.vertical, SaviaSpacing.sm)
                .background(SaviaColor.bg)

                Group {
                    switch selectedSection {
                    case .plants:
                        PlantsTabView(store: store, embedsNavigationStack: false)
                    case .house:
                        HouseTabView(store: store, embedsNavigationStack: false)
                    }
                }
            }
            .background(SaviaColor.bg)
            .navigationTitle("Jardín")
            .toolbar {
                if selectedSection == .plants && !store.rooms.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showingAddPlant = true
                        } label: {
                            Label("Añadir planta", systemImage: "plus")
                        }
                        .accessibilityLabel("Añadir planta")
                    }
                }
            }
            .sheet(isPresented: $showingAddPlant) {
                AddPlantSheet(store: store, defaultRoomID: nil)
            }
            .onChange(of: store.house == nil) { _, isNil in
                if !hasUserPickedSection {
                    selectedSection = isNil ? .house : .plants
                }
            }
        }
    }
}
