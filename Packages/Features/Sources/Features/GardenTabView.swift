import DesignSystem
import SwiftUI

public enum GardenSection: String, CaseIterable, Sendable {
    case plants = "Plantas"
    case house = "Casa"
}

/// Pestaña unificada "Jardín" con cabecera de agua viva y selector entre Plantas y Casa.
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
                gardenWaterHeader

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

                    if selectedSection == .plants && !store.rooms.isEmpty {
                        Button {
                            showingAddPlant = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                    .font(SaviaTypography.caption)
                                Text("Añadir")
                                    .font(SaviaTypography.caption)
                            }
                            .foregroundStyle(SaviaColor.onPrimary)
                            .padding(.horizontal, SaviaSpacing.md)
                            .frame(minHeight: SaviaTouchTarget.minSize)
                            .background(SaviaColor.primary, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Añadir planta")
                    }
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
            .ignoresSafeArea(edges: .top)
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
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

    private var gardenWaterHeader: some View {
        let houseTitle = store.house?.name.uppercased() ?? "TU RINCÓN BOTÁNICO"
        let plantCount = store.plants.count
        let roomCount = store.rooms.count
        let plantsLabel = plantCount == 1 ? "1 planta" : "\(plantCount) plantas"
        let roomsLabel = roomCount == 1 ? "1 estancia" : "\(roomCount) estancias"
        let avgHydration = store.averageGardenHydrationPercent()

        return SaviaWaterHeader(mood: .gardenStream) {
            HStack(alignment: .bottom, spacing: SaviaSpacing.md) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ARROYO DEL JARDÍN · \(houseTitle)")
                        .font(SaviaTypography.micro)
                        .tracking(0.8)
                        .foregroundStyle(SaviaColor.onHeaderMuted)

                    Text("Jardín")
                        .font(SaviaTypography.display)
                        .foregroundStyle(SaviaColor.onHeader)

                    Text("\(plantsLabel) · \(roomsLabel)")
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.onHeaderMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !store.plants.isEmpty {
                    HStack(spacing: 5) {
                        Image(systemName: "drop.fill")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.water)
                            .accessibilityHidden(true)
                        Text("\(avgHydration)%")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                    }
                    .padding(.horizontal, SaviaSpacing.md)
                    .padding(.vertical, 8)
                    .background(SaviaColor.surface, in: Capsule())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Hidratación media del jardín \(avgHydration) por ciento")
                }
            }
        }
    }
}
