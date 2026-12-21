import DesignSystem
import Domain
import SwiftUI

public struct HouseTabView: View {
    @Bindable private var store: GardenStore
    private let embedsNavigationStack: Bool

    @State private var showingCreateHouse = false
    @State private var showingEditHouse = false
    @State private var showingDeleteHouseAlert = false
    @State private var showingCreateRoom = false
    @State private var roomToEdit: Room?
    @State private var roomForNewPlant: Room?

    public init(store: GardenStore, embedsNavigationStack: Bool = true) {
        self.store = store
        self.embedsNavigationStack = embedsNavigationStack
    }

    public var body: some View {
        if embedsNavigationStack {
            NavigationStack {
                houseContent
            }
        } else {
            houseContent
        }
    }

    private var houseContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                if let house = store.house {
                    houseSection(house)
                    roomsSection
                } else {
                    SaviaEmptyState(
                        icon: "house",
                        title: "Registra tu casa",
                        message: "Guardamos solo tu zona aproximada (~1 km), nunca tu dirección exacta.",
                        actionTitle: "Crear mi casa"
                    ) {
                        showingCreateHouse = true
                    }
                }
            }
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.top, embedsNavigationStack ? SaviaSpacing.lg : SaviaSpacing.sm)
            .padding(.bottom, SaviaSpacing.xl)
        }
        .background(SaviaColor.bg)
        .navigationTitle(embedsNavigationStack ? "Casa" : "Jardín")
        .sheet(isPresented: $showingCreateHouse) {
            HouseFormSheet(store: store, existingHouse: nil)
        }
        .sheet(isPresented: $showingEditHouse) {
            if let house = store.house {
                HouseFormSheet(store: store, existingHouse: house)
            }
        }
        .sheet(isPresented: $showingCreateRoom) {
            RoomFormSheet(store: store, existingRoom: nil)
        }
        .sheet(item: $roomToEdit) { room in
            RoomFormSheet(store: store, existingRoom: room)
        }
        .sheet(item: $roomForNewPlant) { room in
            AddPlantSheet(store: store, defaultRoomID: room.id)
        }
        .alert(
            "¿Borrar \(store.house?.name ?? "tu casa")?",
            isPresented: $showingDeleteHouseAlert
        ) {
            Button("Cancelar", role: .cancel) {}
            Button("Borrar casa", role: .destructive) {
                Task { await store.deleteHouse() }
            }
        } message: {
            Text(deleteHouseMessage)
        }
    }

    private func houseSection(_ house: House) -> some View {
        SaviaCard {
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                HStack(alignment: .top, spacing: SaviaSpacing.md) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(SaviaTypography.title)
                        .foregroundStyle(SaviaColor.primary)
                        .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                        .background(
                            SaviaColor.surfaceSubtle,
                            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        Text(house.name)
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.text)
                        Text(house.location.displayName)
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                SaviaBadge(
                    "Ubicación aproximada (~1 km)",
                    tone: .primary,
                    icon: "lock.fill"
                )

                HStack(spacing: SaviaSpacing.sm) {
                    SaviaButton("Editar", variant: .secondary, size: .compact, icon: "pencil") {
                        showingEditHouse = true
                    }
                    SaviaButton("Borrar casa", variant: .destructive, size: .compact, icon: "trash") {
                        showingDeleteHouseAlert = true
                    }
                }
            }
        }
    }

    private var roomsSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.md) {
            Text("Estancias · \(store.rooms.count)")
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            if store.rooms.isEmpty {
                SaviaEmptyState(
                    icon: "square.grid.2x2",
                    title: "Sin estancias todavía",
                    message: "Añade tu primera estancia, por ejemplo el salón o la terraza",
                    actionTitle: "Añadir estancia"
                ) {
                    showingCreateRoom = true
                }
            } else {
                ForEach(store.rooms) { room in
                    roomCard(room)
                }

                SaviaButton("Añadir estancia", variant: .ghost, icon: "plus", fullWidth: true) {
                    showingCreateRoom = true
                }
            }
        }
    }

    private func roomCard(_ room: Room) -> some View {
        let roomPlants = store.plants.filter { $0.roomID == room.id }
        let count = roomPlants.count
        let plantLabel = count == 1 ? "1 planta" : "\(count) plantas"

        return SaviaCard {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Button {
                    roomToEdit = room
                } label: {
                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        HStack(alignment: .center, spacing: SaviaSpacing.md) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text("\(room.name) · \(plantLabel)")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text(room.summaryText)
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Image(systemName: "chevron.right")
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.textMuted)
                                .accessibilityHidden(true)
                        }

                        if !roomPlants.isEmpty {
                            HStack(spacing: SaviaSpacing.xs) {
                                ForEach(Array(roomPlants.prefix(4))) { plant in
                                    SaviaBotanicalSpecimenArt(
                                        scientificName: plant.species.scientificName,
                                        photoData: plant.photoData,
                                        size: 38,
                                        isDiscovered: true
                                    )
                                }
                                if roomPlants.count > 4 {
                                    Text("+\(roomPlants.count - 4)")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                        .padding(.leading, 4)
                                }
                                Spacer()
                            }
                        }

                        FlowChipRow(
                            room: room,
                            baselineLight: store.baselineLight(for: room),
                            shadingParentName: room.shadedByRoomID.flatMap { store.room(for: $0)?.name }
                        )
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(room.name), \(room.placement.displayName.lowercased()), \(room.skyObstruction.displayName.lowercased()), \(plantLabel)")
                    .accessibilityHint("Pulsa para editar esta estancia")
                }
                .buttonStyle(.plain)

                Divider()

                Button {
                    roomForNewPlant = room
                } label: {
                    HStack(spacing: SaviaSpacing.xs) {
                        Image(systemName: "plus.circle.fill")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.primary)
                            .accessibilityHidden(true)
                        Text("Añadir planta en \(room.name)")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.primary)
                        Spacer()
                    }
                    .frame(minHeight: SaviaTouchTarget.minSize)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Añadir planta en \(room.name)")
            }
        }
    }

    private var deleteHouseMessage: String {
        let roomCount = store.rooms.count
        let plantCount = store.plants.count
        let roomsText = roomCount == 1 ? "1 estancia" : "\(roomCount) estancias"
        let plantsText = plantCount == 1 ? "1 planta" : "\(plantCount) plantas"
        return "Se borrarán \(roomsText) y \(plantsText). Esta acción no se puede deshacer"
    }
}

private struct FlowChipRow: View {
    let room: Room
    let baselineLight: LightLevel
    let shadingParentName: String?

    private var attributes: [(icon: String, text: String)] {
        var result: [(String, String)] = [
            (room.placement == .outdoor ? "sun.max" : "house", room.placement.displayName),
            ("safari", room.orientation.displayName),
            ("sun.haze", baselineLight.displayName),
        ]
        if room.hasRetractableAwning {
            result.append(("sun.haze.fill", room.isAwningDeployed ? "Toldo bajado" : "Toldo recogido"))
        }
        if let shadingParentName {
            result.append(("umbrella", "Sombra de \(shadingParentName)"))
        }
        if room.hasHeatPump {
            result.append(("wind", "Bomba frío/calor"))
        }
        if room.hasHeating {
            result.append(("flame", "Calefacción \(Int(room.heatingTemperatureCelsius.rounded()))°"))
        }
        if room.hasAirConditioning {
            result.append(("snowflake", "Aire \(Int(room.coolingTemperatureCelsius.rounded()))°"))
        }
        if room.hasOpenableWindow {
            result.append(("window.vertical.open", "Ventana"))
        }
        if room.placement == .indoor && room.perceivedHumidity != .unspecified {
            result.append(("humidity", room.perceivedHumidity.displayName))
        }
        return result
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SaviaSpacing.sm) {
                ForEach(Array(attributes.enumerated()), id: \.offset) { index, item in
                    if index > 0 {
                        Rectangle()
                            .fill(SaviaColor.border)
                            .frame(width: 1, height: 14)
                            .accessibilityHidden(true)
                    }
                    HStack(spacing: SaviaSpacing.xs) {
                        Image(systemName: item.icon)
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.primary)
                            .accessibilityHidden(true)
                        Text(item.text)
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.text)
                            .fixedSize()
                    }
                }
            }
            .padding(.horizontal, SaviaSpacing.md)
            .padding(.vertical, SaviaSpacing.sm)
        }
        .background(
            SaviaColor.surfaceSubtle,
            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
        )
    }
}
