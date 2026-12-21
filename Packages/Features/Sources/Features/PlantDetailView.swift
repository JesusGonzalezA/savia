import DesignSystem
import Domain
import SwiftUI

struct PlantDetailView: View {
    let store: GardenStore
    let plantID: UUID

    @Environment(\.dismiss) private var dismiss

    @State private var careGuide: CareGuide?
    @State private var careError: String?
    @State private var isLoadingCare = false
    @State private var showingEditSheet = false
    @State private var showingDoctorSheet = false
    @State private var showingMoveDialog = false
    @State private var showingDeleteAlert = false
    @State private var pendingMoveRoom: Room?
    @State private var pendingMoveWarning: EnvironmentAdvice?

    private var plant: Plant? {
        store.plants.first { $0.id == plantID }
    }

    private var displayName: String {
        guard let plant else { return "Planta" }
        return store.displayNamesByPlantID()[plant.id] ?? plant.baseDisplayName
    }

    var body: some View {
        ScrollView {
            if let plant {
                let room = store.room(for: plant.roomID)
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    headerSection(plant: plant, room: room)
                    wateringStatusSection(plant: plant)
                    if let tip = store.relocationAdvice(for: plant.id) {
                        SaviaBanner(
                            variant: .info,
                            title: "Consejo de ubicación",
                            message: tip.suggestedRoomName.map { "\(tip.message) Sugerencia: mover a \($0)." } ?? tip.message,
                            icon: "sun.max"
                        )
                    }
                    careSection(plant: plant)
                    healthHistorySection(plant: plant)
                    actionsSection(plant: plant)
                }
                .padding(SaviaSpacing.lg)
            }
        }
        .background(SaviaColor.bg)
        .navigationTitle(displayName)
        .task(id: plant?.species.scientificName) {
            if let speciesName = plant?.species.scientificName {
                await loadCareGuide(for: speciesName)
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            if let plant {
                EditPlantSheet(store: store, plant: plant)
            }
        }
        .sheet(isPresented: $showingDoctorSheet) {
            if let plant {
                DoctorFlowSheet(store: store, plant: plant)
            }
        }
        .confirmationDialog("Mover a otra estancia", isPresented: $showingMoveDialog, titleVisibility: .visible) {
            if let plant {
                ForEach(store.rooms.filter { $0.id != plant.roomID }) { room in
                    Button(room.name) {
                        if let warning = store.relocationWarning(for: plant, movingTo: room) {
                            pendingMoveRoom = room
                            pendingMoveWarning = warning
                        } else {
                            Task { try? await store.movePlant(id: plant.id, toRoom: room.id) }
                        }
                    }
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
        .alert(
            "¿Mover a \(pendingMoveRoom?.name ?? "") igualmente?",
            isPresented: Binding(
                get: { pendingMoveRoom != nil },
                set: { if !$0 { pendingMoveRoom = nil; pendingMoveWarning = nil } }
            )
        ) {
            Button("Cancelar", role: .cancel) {
                pendingMoveRoom = nil
                pendingMoveWarning = nil
            }
            Button("Mover igualmente") {
                if let room = pendingMoveRoom {
                    Task { try? await store.movePlant(id: plantID, toRoom: room.id) }
                }
                pendingMoveRoom = nil
                pendingMoveWarning = nil
            }
        } message: {
            Text(pendingMoveWarning?.message ?? "")
        }
        .alert("¿Borrar \(displayName)?", isPresented: $showingDeleteAlert) {
            Button("Cancelar", role: .cancel) {}
            Button("Borrar planta", role: .destructive) {
                Task {
                    await store.deletePlant(id: plantID)
                    dismiss()
                }
            }
        } message: {
            Text("Se borrará \(displayName) y sus fotos. Esta acción no se puede deshacer")
        }
    }

    private func headerSection(plant: Plant, room: Room?) -> some View {
        SaviaCard {
            HStack(spacing: SaviaSpacing.md) {
                PlantThumbnail(photoData: plant.photoData, size: 72)

                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    Text(displayName)
                        .font(SaviaTypography.title)
                        .foregroundStyle(SaviaColor.text)
                    Text(plant.species.scientificName)
                        .font(SaviaTypography.subhead.italic())
                        .foregroundStyle(SaviaColor.textMuted)
                    if let room {
                        let effectiveLight = store.effectiveLight(for: plant, in: room)
                        HStack(spacing: SaviaSpacing.xs) {
                            SaviaChip(
                                room.name,
                                icon: room.placement == .outdoor ? "sun.max" : "house"
                            )
                            SaviaBadge(
                                effectiveLight.displayName,
                                tone: .primary,
                                icon: "sun.max"
                            )
                        }
                        HStack(spacing: SaviaSpacing.xs) {
                            SaviaBadge(plant.lightExposure.shortName, tone: .neutral, icon: "mappin")
                            if plant.climateExposure != .away {
                                SaviaBadge(
                                    plant.climateExposure.displayName,
                                    tone: .warn,
                                    icon: plant.climateExposure == .nearHeating ? "flame" : "snowflake"
                                )
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func wateringStatusSection(plant: Plant) -> some View {
        let calendar = Calendar.current
        let lastText: String = {
            guard let last = plant.lastWateredAt else { return "Sin riegos registrados" }
            if calendar.isDateInToday(last) { return "Regada hoy" }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "es_ES")
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return "Último riego: \(formatter.string(from: last))"
        }()
        let nextText: String = {
            guard let next = plant.nextWateringDate else { return "Pendiente hoy" }
            if calendar.isDateInToday(next) { return "Próximo riego: hoy" }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "es_ES")
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            return "Próximo riego: \(formatter.string(from: next))"
        }()

        return SaviaCard(isCompact: true) {
            HStack(spacing: SaviaSpacing.md) {
                Image(systemName: "drop.fill")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.water)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    Text(lastText)
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.text)
                    Text(nextText)
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func careSection(plant: Plant) -> some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.md) {
            Text("Cuidados")
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            if isLoadingCare {
                ProgressView("Preparando ficha de cuidados...")
                    .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
            } else if let careGuide {
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: SaviaSpacing.sm
                ) {
                    careCard(title: "Luz", icon: "sun.max", value: careGuide.lightSummary)
                    careCard(title: "Riego", icon: "drop", value: careGuide.wateringSummary)
                    careCard(title: "Humedad", icon: "humidity", value: careGuide.humiditySummary)
                    careCard(title: "Temperatura", icon: "thermometer.medium", value: careGuide.temperatureSummary)
                }

                if careGuide.toxicToPets {
                    SaviaBanner(
                        variant: .danger,
                        title: "Tóxica para mascotas",
                        message: "Mantenla fuera del alcance de perros y gatos."
                    )
                }

                Text(
                    careGuide.source == .localCatalog
                        ? "Ficha botánica local de Savia (sin consumo de IA)."
                        : "Consejos generados por IA (Gemini) y guardados en este iPhone; pueden contener errores."
                )
                .font(SaviaTypography.caption)
                .foregroundStyle(SaviaColor.textMuted)
            } else if let careError {
                SaviaBanner(
                    variant: .warning,
                    title: "Ficha no disponible",
                    message: careError
                )
                SaviaButton("Reintentar", variant: .secondary, size: .compact) {
                    Task { await loadCareGuide(for: plant.species.scientificName) }
                }
            }
        }
    }

    private func careCard(title: String, icon: String, value: String) -> some View {
        SaviaCard(isCompact: true) {
            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                HStack(spacing: SaviaSpacing.xs) {
                    Image(systemName: icon)
                        .font(SaviaTypography.caption)
                        .foregroundStyle(SaviaColor.primary)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(SaviaTypography.caption)
                        .foregroundStyle(SaviaColor.textMuted)
                }
                Text(value)
                    .font(SaviaTypography.subhead.weight(.semibold))
                    .foregroundStyle(SaviaColor.text)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func healthHistorySection(plant: Plant) -> some View {
        let records = store.diagnoses(for: plant.id)
        return VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            if !records.isEmpty {
                Text("Historial de salud")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)

                ForEach(records) { record in
                    SaviaCard(isCompact: true) {
                        HStack(spacing: SaviaSpacing.md) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text(record.result.primaryHypothesis)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text(record.symptoms.map(\.title).joined(separator: " · "))
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            SaviaBadge(
                                record.isResolved ? "Resuelto" : "En seguimiento",
                                tone: record.isResolved ? .primary : .warn
                            )
                        }
                    }
                }
            }
        }
    }

    private func actionsSection(plant: Plant) -> some View {
        VStack(spacing: SaviaSpacing.sm) {
            SaviaButton("¿Qué le pasa?", icon: "stethoscope", fullWidth: true) {
                showingDoctorSheet = true
            }
            if !store.isUITestMode && store.geminiSuffix == nil {
                SaviaBanner(
                    variant: .info,
                    title: "Clave de Gemini necesaria",
                    message: "Configura tu clave de Gemini en Ajustes para analizar síntomas y fotos con el doctor."
                )
            }
            SaviaButton("Editar planta", variant: .secondary, icon: "pencil", fullWidth: true) {
                showingEditSheet = true
            }
            if store.rooms.count > 1 {
                SaviaButton("Mover de estancia", variant: .ghost, icon: "arrow.left.arrow.right", fullWidth: true) {
                    showingMoveDialog = true
                }
            }
            SaviaButton("Borrar planta", variant: .destructive, icon: "trash", fullWidth: true) {
                showingDeleteAlert = true
            }
        }
    }

    private func loadCareGuide(for scientificName: String) async {
        isLoadingCare = true
        defer { isLoadingCare = false }
        careError = nil
        do {
            careGuide = try await store.careGuide(for: scientificName)
        } catch {
            careGuide = nil
            careError = GardenStore.userMessage(for: error)
        }
    }
}

private struct EditPlantSheet: View {
    let store: GardenStore
    let plant: Plant

    @Environment(\.dismiss) private var dismiss

    @State private var nickname: String
    @State private var speciesText: String
    @State private var lightExposure: PlantLightExposure
    @State private var lightCalibration: LightCalibration
    @State private var climateExposure: ClimateExposure
    @State private var errorMessage: String?

    init(store: GardenStore, plant: Plant) {
        self.store = store
        self.plant = plant
        _nickname = State(initialValue: plant.nickname ?? "")
        _speciesText = State(initialValue: plant.species.scientificName)
        _lightExposure = State(initialValue: plant.lightExposure)
        _lightCalibration = State(initialValue: plant.lightCalibration)
        _climateExposure = State(initialValue: plant.climateExposure)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        if let errorMessage {
                            SaviaBanner(
                                variant: .danger,
                                title: "Revisa los datos",
                                message: errorMessage
                            )
                        }

                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Apodo")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            TextField("Por ejemplo, Costilla", text: $nickname)
                                .font(SaviaTypography.body)
                                .padding(SaviaSpacing.md)
                                .frame(minHeight: SaviaTouchTarget.minSize)
                                .background(
                                    SaviaColor.surface,
                                    in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                        .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                                }
                                .accessibilityLabel("Editar apodo")
                        }

                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Especie")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            TextField("Nombre científico", text: $speciesText)
                                .font(SaviaTypography.body)
                                .padding(SaviaSpacing.md)
                                .frame(minHeight: SaviaTouchTarget.minSize)
                                .background(
                                    SaviaColor.surface,
                                    in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                        .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                                }
                                .accessibilityLabel("Editar especie")
                        }

                        if let room = store.room(for: plant.roomID) {
                            let exposureOptions = PlantLightExposure.options(for: room.placement)
                            let climateOptions = ClimateExposure.availableOptions(for: room)
                            let previewLight = store.effectiveLightPreview(
                                room: room,
                                exposure: lightExposure,
                                calibration: lightCalibration
                            )

                            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                                Text("Posición y luz")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: SaviaSpacing.xs) {
                                        ForEach(exposureOptions, id: \.self) { option in
                                            SaviaChip(
                                                option.shortName,
                                                icon: option.isOutdoor ? "sun.max" : "window.vertical.closed",
                                                isSelected: lightExposure == option
                                            ) {
                                                lightExposure = option
                                            }
                                        }
                                    }
                                }

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: SaviaSpacing.xs) {
                                        ForEach(LightCalibration.allCases, id: \.self) { option in
                                            SaviaChip(
                                                option.displayName,
                                                icon: "slider.horizontal.3",
                                                isSelected: lightCalibration == option
                                            ) {
                                                lightCalibration = option
                                            }
                                        }
                                    }
                                }

                                SaviaBadge(
                                    "Luz estimada aquí: \(previewLight.displayName)",
                                    tone: .primary,
                                    icon: "sun.max"
                                )
                            }

                            if climateOptions.count > 1 {
                                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                                    Text("Proximidad a climatización")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: SaviaSpacing.xs) {
                                            ForEach(climateOptions, id: \.self) { option in
                                                SaviaChip(
                                                    option.displayName,
                                                    icon: option == .nearHeating ? "flame" : (option == .underAC ? "snowflake" : "leaf"),
                                                    isSelected: climateExposure == option
                                                ) {
                                                    climateExposure = option
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(SaviaSpacing.lg)
                }
                .scrollDismissesKeyboard(.interactively)

                VStack(spacing: 0) {
                    Divider()
                    SaviaButton("Guardar cambios", icon: "checkmark", fullWidth: true) {
                        Task { await save() }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                }
                .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle("Editar planta")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func save() async {
        errorMessage = nil
        do {
            let updatedSpecies = try Species(
                scientificName: speciesText,
                commonName: speciesText == plant.species.scientificName ? plant.species.commonName : nil
            )
            let updatedPlant = try Plant(
                id: plant.id,
                species: updatedSpecies,
                nickname: nickname,
                roomID: plant.roomID,
                photoData: plant.photoData,
                lastWateredAt: plant.lastWateredAt,
                nextWateringDate: plant.nextWateringDate,
                customWateringIntervalDays: plant.customWateringIntervalDays,
                lightExposure: lightExposure,
                lightCalibration: lightCalibration,
                climateExposure: climateExposure
            )
            try await store.updatePlant(updatedPlant)
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
