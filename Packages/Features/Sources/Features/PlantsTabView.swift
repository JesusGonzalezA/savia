import DesignSystem
import Domain
import SwiftUI

public struct PlantsTabView: View {
    @Bindable private var store: GardenStore
    private let embedsNavigationStack: Bool

    @State private var searchQuery = ""
    @State private var selectedRoomID: UUID?
    @State private var showingAddPlant = false

    public init(store: GardenStore, embedsNavigationStack: Bool = true) {
        self.store = store
        self.embedsNavigationStack = embedsNavigationStack
    }

    public var body: some View {
        if embedsNavigationStack {
            NavigationStack {
                plantsContent
            }
        } else {
            plantsContent
        }
    }

    private var plantsContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                if store.rooms.isEmpty {
                    SaviaEmptyState(
                        icon: "square.grid.2x2",
                        title: "Crea primero una estancia",
                        message: "Crea primero una estancia en Casa para poder colocar tus plantas"
                    )
                } else {
                    searchBar
                    roomFilterRow
                    contentSection
                }
            }
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.top, embedsNavigationStack ? SaviaSpacing.lg : SaviaSpacing.sm)
            .padding(.bottom, SaviaSpacing.xl)
        }
        .background(SaviaColor.bg)
        .navigationTitle(embedsNavigationStack ? "Plantas" : "Jardín")
        .toolbar {
            if embedsNavigationStack && !store.rooms.isEmpty {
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
            AddPlantSheet(store: store, defaultRoomID: selectedRoomID)
        }
    }

    private var searchBar: some View {
        HStack(spacing: SaviaSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(SaviaColor.textMuted)
                .accessibilityHidden(true)

            TextField("Buscar planta", text: $searchQuery)
                .font(SaviaTypography.body)
                .autocorrectionDisabled()
                .accessibilityLabel("Buscar planta")

            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(SaviaColor.textMuted)
                        .frame(minWidth: SaviaTouchTarget.minSize, minHeight: SaviaTouchTarget.minSize)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Limpiar búsqueda")
            }
        }
        .padding(.horizontal, SaviaSpacing.md)
        .frame(minHeight: SaviaTouchTarget.minSize)
        .background(SaviaColor.surfaceSubtle, in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
        }
    }

    private var roomFilterRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: SaviaSpacing.xs) {
                SaviaChip("Todas", isSelected: selectedRoomID == nil) {
                    selectedRoomID = nil
                }
                ForEach(store.rooms) { room in
                    SaviaChip(
                        room.name,
                        icon: room.placement == .outdoor ? "sun.max" : "house",
                        isSelected: selectedRoomID == room.id
                    ) {
                        selectedRoomID = room.id
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var contentSection: some View {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let grouped = store.plantsGroupedByRoom(query: searchQuery, roomFilterID: selectedRoomID)
        let displayNames = store.displayNamesByPlantID()
        let totalResults = grouped.reduce(0) { $0 + $1.1.count }

        if !trimmedQuery.isEmpty && totalResults == 0 {
            SaviaEmptyState(
                icon: "magnifyingglass",
                title: "Sin coincidencias",
                message: "No tienes ninguna planta que coincida con \(trimmedQuery)"
            )
        } else if totalResults == 0 && trimmedQuery.isEmpty {
            if let filterID = selectedRoomID, let room = store.room(for: filterID) {
                SaviaEmptyState(
                    icon: "leaf",
                    title: "Aún no hay plantas en el \(room.name)",
                    message: "Haz una foto o escribe su especie para añadir la primera.",
                    actionTitle: "Añadir planta"
                ) {
                    showingAddPlant = true
                }
            } else {
                SaviaEmptyState(
                    icon: "camera",
                    title: "Aún no tienes plantas",
                    message: "Haz una foto para identificar tu primera planta y crear su ficha de cuidados.",
                    actionTitle: "Añadir planta"
                ) {
                    showingAddPlant = true
                }
            }
        } else {
            ForEach(grouped, id: \.0.id) { room, roomPlants in
                if trimmedQuery.isEmpty || !roomPlants.isEmpty {
                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text(room.name)
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)

                        if roomPlants.isEmpty {
                            SaviaCard(isCompact: true, isSubtle: true) {
                                Text("Aún no hay plantas en el \(room.name)")
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                        } else {
                            ForEach(roomPlants) { plant in
                                let displayName = displayNames[plant.id] ?? plant.baseDisplayName
                                let habitat = store.speciesHabitat(for: plant.species.scientificName)
                                let hydration = store.hydrationLevel(for: plant)
                                let rec = store.wateringRecommendation(for: plant, in: room)
                                PlantRowCard(
                                    store: store,
                                    plant: plant,
                                    displayName: displayName,
                                    roomName: room.name,
                                    habitatName: habitat.displayName,
                                    hydrationLevel: hydration,
                                    hydrationSubtitle: hydrationSubtitle(for: plant, recommendation: rec)
                                )
                            }
                        }
                    }
                }
            }

            SaviaButton("Añadir planta", icon: "camera", fullWidth: true) {
                showingAddPlant = true
            }
        }
    }

    private func hydrationSubtitle(for plant: Plant, recommendation: WateringRecommendation) -> String {
        let calendar = Calendar.current
        if let last = plant.lastWateredAt, calendar.isDateInToday(last) {
            return "Agua recién absorbida · \(recommendation.amountMilliliters) ml"
        }
        let today = calendar.startOfDay(for: Date())
        guard let next = plant.nextWateringDate else {
            return "Sustrato seco · pide \(recommendation.amountMilliliters) ml hoy"
        }
        let days = calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: next)).day ?? 0
        if days <= 0 {
            return "Sustrato seco · pide \(recommendation.amountMilliliters) ml hoy"
        } else if days == 1 {
            return "Próximo riego mañana · \(recommendation.amountMilliliters) ml"
        }
        return "Humedad tranquila · riego en \(days) días (\(recommendation.amountMilliliters) ml)"
    }
}

private struct PlantRowCard: View {
    let store: GardenStore
    let plant: Plant
    let displayName: String
    let roomName: String
    let habitatName: String
    let hydrationLevel: Double
    let hydrationSubtitle: String

    var body: some View {
        let pct = Int((hydrationLevel * 100).rounded())
        let isThirsty = hydrationLevel < 0.35

        SaviaCard(isCompact: true) {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                HStack(spacing: SaviaSpacing.sm) {
                    NavigationLink {
                        PlantDetailView(store: store, plantID: plant.id)
                    } label: {
                        HStack(spacing: SaviaSpacing.md) {
                            SaviaBotanicalSpecimenArt(
                                scientificName: plant.species.scientificName,
                                photoData: plant.photoData,
                                size: 58,
                                isDiscovered: true
                            )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(displayName)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text(plant.species.scientificName)
                                    .font(SaviaTypography.subhead.italic())
                                    .foregroundStyle(SaviaColor.textMuted)
                                Text("\(roomName) · \(habitatName)")
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.primary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .contentShape(Rectangle())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(displayName), \(plant.species.scientificName), en \(roomName)")
                        .accessibilityHint("Pulsa para ver la ficha y cuidados")
                    }
                    .buttonStyle(.plain)

                    Button {
                        Task { try? await store.markWatered(plantID: plant.id) }
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: "drop.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("\(pct)%")
                                .font(SaviaTypography.micro)
                        }
                        .foregroundStyle(isThirsty ? SaviaColor.warn : SaviaColor.water)
                        .frame(width: 46, height: 46)
                        .background(
                            isThirsty ? SaviaColor.warnTint : SaviaColor.waterTint,
                            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                .strokeBorder(
                                    (isThirsty ? SaviaColor.warn : SaviaColor.water).opacity(0.45),
                                    lineWidth: 1.5
                                )
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hidratar \(displayName), hidratación \(pct) por ciento")
                }

                SaviaHydrationBar(level: hydrationLevel, subtitle: hydrationSubtitle)
            }
        }
    }
}

struct PlantThumbnail: View {
    let photoData: Data?
    var size: CGFloat = SaviaTouchTarget.buttonHeight + SaviaSpacing.sm

    var body: some View {
        Group {
            if let photoData, let image = platformImage(from: photoData) {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "leaf.fill")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.primary)
            }
        }
        .frame(width: size, height: size)
        .background(SaviaColor.surfaceSubtle)
        .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous))
        .accessibilityHidden(true)
    }

    private func platformImage(from data: Data) -> Image? {
        #if os(iOS)
        UIImage(data: data).map(Image.init(uiImage:))
        #else
        NSImage(data: data).map(Image.init(nsImage:))
        #endif
    }
}
