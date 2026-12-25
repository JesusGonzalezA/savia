import DesignSystem
import Domain
import Observation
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
    @State private var showingWateringHistory = false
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
                    wateringStatusSection(plant: plant, room: room)
                    if let room {
                        adaptiveLearningSection(plant: plant, room: room)
                        careScheduleSection(plant: plant, room: room)
                    }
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
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.top, SaviaSpacing.lg)
                .padding(.bottom, SaviaSpacing.xl)
            }
        }
        .background(SaviaColor.bg)
        .navigationTitle(displayName)
        #if os(iOS)
        .toolbar(.visible, for: .navigationBar)
        #endif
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
        .sheet(isPresented: $showingWateringHistory) {
            WateringHistorySheet(store: store, plantID: plantID, plantName: displayName)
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
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                HStack(alignment: .center, spacing: SaviaSpacing.md) {
                    SaviaBotanicalSpecimenArt(
                        scientificName: plant.species.scientificName,
                        photoData: plant.photoData,
                        size: 76,
                        isDiscovered: true
                    )

                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        let habitat = store.speciesHabitat(for: plant.species.scientificName)
                        Text(displayName)
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.text)
                        Text(plant.species.scientificName)
                            .font(SaviaTypography.subhead.italic())
                            .foregroundStyle(SaviaColor.textMuted)
                        if let room {
                            HStack(spacing: SaviaSpacing.xs) {
                                Image(systemName: room.placement == .outdoor ? "sun.max.fill" : "house.fill")
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.primary)
                                    .accessibilityHidden(true)
                                Text("\(room.name) · \(habitat.displayName)")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.primary)
                            }
                        } else {
                            HStack(spacing: SaviaSpacing.xs) {
                                Image(systemName: habitat.iconName)
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.primary)
                                    .accessibilityHidden(true)
                                Text(habitat.displayName)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.primary)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let room {
                    let effectiveLight = store.effectiveLight(for: plant, in: room)
                    Divider()

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: SaviaSpacing.md),
                            GridItem(.flexible(), spacing: SaviaSpacing.md),
                        ],
                        alignment: .leading,
                        spacing: SaviaSpacing.md
                    ) {
                        plantSpecItem(
                            icon: "sun.max.fill",
                            tint: SaviaColor.primary,
                            tintBackground: SaviaColor.primaryTint,
                            label: "Luz",
                            value: effectiveLight.displayName
                        )
                        plantSpecItem(
                            icon: "mappin.and.ellipse",
                            tint: SaviaColor.text,
                            tintBackground: SaviaColor.surfaceSubtle,
                            label: "Posición",
                            value: plant.lightExposure.shortName
                        )
                        plantSpecItem(
                            icon: "leaf.fill",
                            tint: SaviaColor.primary,
                            tintBackground: SaviaColor.primaryTint,
                            label: "Tamaño",
                            value: plant.size.displayName
                        )
                        plantSpecItem(
                            icon: "drop.fill",
                            tint: plant.hasDrainageSaucer ? SaviaColor.water : SaviaColor.textMuted,
                            tintBackground: plant.hasDrainageSaucer ? SaviaColor.waterTint : SaviaColor.surfaceSubtle,
                            label: "Plato",
                            value: plant.hasDrainageSaucer ? "Con plato" : "Sin plato"
                        )
                    }

                    if plant.climateExposure != .away {
                        HStack(spacing: SaviaSpacing.sm) {
                            Image(systemName: climateBadgeIcon(for: plant.climateExposure))
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.warn)
                                .frame(width: 32, height: 32)
                                .background(
                                    SaviaColor.surface,
                                    in: RoundedRectangle(cornerRadius: SaviaRadius.xs, style: .continuous)
                                )
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 1) {
                                Text("Climatización")
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.textMuted)
                                Text(plant.climateExposure.displayName)
                                    .font(SaviaTypography.subhead.weight(.semibold))
                                    .foregroundStyle(SaviaColor.text)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(SaviaSpacing.sm)
                        .background(
                            SaviaColor.warnTint,
                            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                .strokeBorder(SaviaColor.warn.opacity(0.35), lineWidth: 1)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Climatización: \(plant.climateExposure.displayName)")
                    }
                }
            }
        }
    }

    private func plantSpecItem(
        icon: String,
        tint: Color,
        tintBackground: Color,
        label: String,
        value: String
    ) -> some View {
        HStack(alignment: .center, spacing: SaviaSpacing.sm) {
            Image(systemName: icon)
                .font(SaviaTypography.subhead.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(
                    tintBackground,
                    in: RoundedRectangle(cornerRadius: SaviaRadius.xs, style: .continuous)
                )
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.textMuted)
                Text(value)
                    .font(SaviaTypography.subhead.weight(.semibold))
                    .foregroundStyle(SaviaColor.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): \(value)")
    }

    private func wateringStatusSection(plant: Plant, room: Room?) -> some View {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none

        let rec = room.map { store.wateringRecommendation(for: plant, in: $0) }
        let intervalDays = plant.customWateringIntervalDays ?? rec?.intervalDays ?? 7
        let lastText: String = {
            guard let last = plant.lastWateredAt else { return "Sin riegos registrados" }
            if calendar.isDateInToday(last) { return "Regada hoy" }
            return "Último riego: \(formatter.string(from: last))"
        }()
        let nextText: String = {
            guard let next = plant.nextWateringDate else { return "Próximo riego: hoy" }
            if calendar.isDateInToday(next) { return "Próximo riego: hoy" }
            return "Próximo riego: \(formatter.string(from: next))"
        }()
        let amountText = rec.map { "\($0.amountMilliliters) ml · cada \(intervalDays) días" } ?? "Cada \(intervalDays) días"

        return SaviaCard(isCompact: true) {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    HStack(spacing: SaviaSpacing.md) {
                        Image(systemName: "drop.fill")
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.water)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            Text(nextText)
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Text("\(lastText) · \(amountText)")
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if plant.hasDrainageSaucer {
                        Text("Tiene plato: vacía el agua sobrante 15 minutos después de regar.")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.textMuted)
                    }

                    if let room {
                        let effectiveLight = store.effectiveLight(for: plant, in: room)
                        let atmosphere = store.currentAtmosphere()
                        HStack(spacing: SaviaSpacing.xs) {
                            Image(systemName: "sun.max.fill")
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.warn)
                                .accessibilityHidden(true)
                            Text("Luminosidad: \(effectiveLight.displayName) (\(room.orientation.displayName) · \(atmosphere.seasonDisplayName))")
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                    }
                }
                .accessibilityElement(children: .combine)

                Divider()

                HStack(spacing: SaviaSpacing.sm) {
                    SaviaButton("Histórico", variant: .secondary, size: .compact, icon: "clock.arrow.circlepath") {
                        showingWateringHistory = true
                    }
                    .accessibilityLabel("Ver y editar histórico de riego")

                    if plant.lastWateredAt != nil {
                        SaviaButton("Deshacer riego", variant: .ghost, size: .compact, icon: "arrow.uturn.backward") {
                            Task {
                                try? await store.undoLastWatering(plantID: plant.id)
                            }
                        }
                        .accessibilityLabel("Deshacer último riego")
                    }
                }
            }
        }
    }

    private func adaptiveLearningSection(plant: Plant, room: Room) -> some View {
        let adjustment = store.adaptiveAdjustment(for: plant.id)
        let history = store.wateringHistory(for: plant.id)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .short
        formatter.timeStyle = .none

        return VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            HStack {
                Text("Aprendizaje de riego")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)
                Spacer()
                if adjustment.sampleCount > 0 {
                    let pct = Int((adjustment.confidence * 100).rounded())
                    SaviaBadge("Confianza \(pct)%", tone: .primary, icon: "sparkles")
                }
            }

            SaviaCard(isCompact: true) {
                VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                    Text(adjustment.summaryText)
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)

                    Text("¿Cómo ves el ritmo de riego?")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.text)

                    HStack(spacing: SaviaSpacing.xs) {
                        ForEach(WateringFeedback.allCases, id: \.self) { option in
                            Button {
                                Task {
                                    try? await store.recordWateringFeedback(plantID: plant.id, feedback: option)
                                }
                            } label: {
                                Text(option.displayName)
                                    .font(SaviaTypography.caption.weight(.semibold))
                                    .foregroundStyle(SaviaColor.text)
                                    .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
                                    .background(
                                        SaviaColor.surfaceSubtle,
                                        in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                    )
                                    .overlay {
                                        RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                            .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                                    }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Feedback de riego: \(option.displayName)")
                        }
                    }

                    if !history.isEmpty {
                        Divider()
                        HStack {
                            Text("Histórico reciente")
                                .font(SaviaTypography.caption.weight(.semibold))
                                .foregroundStyle(SaviaColor.textMuted)
                            Spacer()
                            Button("Ver y editar") {
                                showingWateringHistory = true
                            }
                            .font(SaviaTypography.caption.weight(.semibold))
                            .foregroundStyle(SaviaColor.primary)
                            .accessibilityLabel("Abrir histórico completo de riego")
                        }

                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            ForEach(Array(history.prefix(5))) { event in
                                HStack(spacing: SaviaSpacing.sm) {
                                    Image(systemName: event.kind.sfSymbol)
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.primary)
                                        .frame(width: 18)
                                        .accessibilityHidden(true)

                                    Text(event.kind.displayTitle)
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.text)

                                    if let ml = event.amountMilliliters {
                                        Text("· \(ml) ml")
                                            .font(SaviaTypography.caption)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }

                                    Spacer()

                                    Text(formatter.string(from: event.date))
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func careScheduleSection(plant: Plant, room: Room) -> some View {
        let status = store.careStatus(for: plant, in: room)
        return VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Abono y antiplagas")
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            SaviaCard(isCompact: true) {
                VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                    HStack(alignment: .center, spacing: SaviaSpacing.sm) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            Text("Abonar / fertilizar")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Text(status.fertilizeSummary)
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if status.nextFertilizeDate != nil {
                            SaviaButton("Abonar", variant: .secondary, size: .compact) {
                                Task { try? await store.markFertilized(plantID: plant.id) }
                            }
                            .accessibilityLabel("Marcar abono hecho hoy")
                        }
                    }

                    Divider()

                    HStack(alignment: .center, spacing: SaviaSpacing.sm) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            Text("Preventivo antiplagas")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Text(status.preventiveSummary)
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        SaviaButton("Hecho", variant: .secondary, size: .compact) {
                            Task { try? await store.markPreventiveTreatmentDone(plantID: plant.id) }
                        }
                        .accessibilityLabel("Marcar preventivo antiplagas hecho hoy")
                    }
                }
            }
        }
    }

    private func careSection(plant: Plant) -> some View {
        let needs = SpeciesEnvironmentNeeds.forSpecies(plant.species.scientificName)
        return VStack(alignment: .leading, spacing: SaviaSpacing.md) {
            Text("Cuidados")
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            HStack(alignment: .top, spacing: SaviaSpacing.sm) {
                careCard(
                    title: "Hábitat",
                    icon: needs.habitat.iconName,
                    value: needs.habitat.displayName
                )
                careCard(
                    title: "Clima frío",
                    icon: "snowflake",
                    value: needs.coldSensitive ? "Sensible al frío" : "Resiste heladas leves"
                )
            }
            .fixedSize(horizontal: false, vertical: true)

            if isLoadingCare {
                ProgressView("Preparando ficha de cuidados...")
                    .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
            } else if let careGuide {
                VStack(spacing: SaviaSpacing.sm) {
                    HStack(alignment: .top, spacing: SaviaSpacing.sm) {
                        careCard(title: "Luz", icon: "sun.max", value: careGuide.lightSummary)
                        careCard(title: "Riego", icon: "drop", value: careGuide.wateringSummary)
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    HStack(alignment: .top, spacing: SaviaSpacing.sm) {
                        careCard(title: "Humedad", icon: "humidity", value: careGuide.humiditySummary)
                        careCard(title: "Temperatura", icon: "thermometer.medium", value: careGuide.temperatureSummary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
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
                        ? "Ficha botánica local de Savia."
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
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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

fileprivate func climateBadgeIcon(for option: ClimateExposure) -> String {
    switch option {
    case .nearHeating: "flame"
    case .underAC: "snowflake"
    case .nearHeatingAndAC, .underHeatPump: "wind"
    case .away: "leaf"
    }
}

/// Borrador aislado para apodo y especie: evita re-evaluar el resto del formulario
/// de edición (cálculo de luz y chips) en cada pulsación del teclado.
@MainActor
@Observable
private final class PlantIdentityDraft {
    var nickname: String
    var speciesText: String

    init(nickname: String, speciesText: String) {
        self.nickname = nickname
        self.speciesText = speciesText
    }
}

private struct PlantIdentityFieldsSection: View {
    @Bindable var draft: PlantIdentityDraft

    var body: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Apodo")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                TextField("Por ejemplo, Costilla", text: $draft.nickname)
                    .font(SaviaTypography.body)
                    .submitLabel(.done)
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
                TextField("Nombre científico", text: $draft.speciesText)
                    .font(SaviaTypography.body)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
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
        }
    }
}

private struct EditPlantSheet: View {
    let store: GardenStore
    let plant: Plant

    @Environment(\.dismiss) private var dismiss

    @State private var identityDraft: PlantIdentityDraft
    @State private var lightExposure: PlantLightExposure
    @State private var lightCalibration: LightCalibration
    @State private var climateExposure: ClimateExposure
    @State private var plantSize: PlantSize
    @State private var hasDrainageSaucer: Bool
    @State private var errorMessage: String?

    init(store: GardenStore, plant: Plant) {
        self.store = store
        self.plant = plant
        _identityDraft = State(
            initialValue: PlantIdentityDraft(
                nickname: plant.nickname ?? "",
                speciesText: plant.species.scientificName
            )
        )
        _lightExposure = State(initialValue: plant.lightExposure)
        _lightCalibration = State(initialValue: plant.lightCalibration)
        _climateExposure = State(initialValue: plant.climateExposure)
        _plantSize = State(initialValue: plant.size)
        _hasDrainageSaucer = State(initialValue: plant.hasDrainageSaucer)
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

                        PlantIdentityFieldsSection(draft: identityDraft)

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

                            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                                Text("Tamaño de planta y maceta")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: SaviaSpacing.xs) {
                                        ForEach(PlantSize.allCases, id: \.self) { size in
                                            SaviaChip(size.displayName, icon: "leaf", isSelected: plantSize == size) {
                                                plantSize = size
                                            }
                                        }
                                    }
                                }

                                SaviaCard(isCompact: true) {
                                    SaviaToggle(
                                        "Tiene plato de agua",
                                        subtitle: "Te avisaremos para vaciar el sobrante tras regar",
                                        isOn: $hasDrainageSaucer
                                    )
                                }
                            }

                            if climateOptions.count > 1 {
                                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                                    Text("Proximidad a climatización")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)

                                    if (room.hasHeating && room.hasAirConditioning) || room.hasHeatPump {
                                        Text("Puedes marcar calefacción y aire a la vez; la bomba frío/calor aplica en invierno y verano.")
                                            .font(SaviaTypography.caption)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: SaviaSpacing.xs) {
                                            ForEach(climateOptions, id: \.self) { option in
                                                SaviaChip(
                                                    option.displayName,
                                                    icon: climateBadgeIcon(for: option),
                                                    isSelected: climateExposure.isSelectedOption(option)
                                                ) {
                                                    climateExposure = climateExposure.toggling(option)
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
            let speciesText = identityDraft.speciesText
            let updatedSpecies = try Species(
                scientificName: speciesText,
                commonName: speciesText == plant.species.scientificName ? plant.species.commonName : nil
            )
            let updatedPlant = try Plant(
                id: plant.id,
                species: updatedSpecies,
                nickname: identityDraft.nickname,
                roomID: plant.roomID,
                photoData: plant.photoData,
                lastWateredAt: plant.lastWateredAt,
                nextWateringDate: plant.nextWateringDate,
                customWateringIntervalDays: plant.customWateringIntervalDays,
                lightExposure: lightExposure,
                lightCalibration: lightCalibration,
                climateExposure: climateExposure,
                size: plantSize,
                hasDrainageSaucer: hasDrainageSaucer,
                lastFertilizedAt: plant.lastFertilizedAt,
                lastPreventiveTreatmentAt: plant.lastPreventiveTreatmentAt
            )
            try await store.updatePlant(updatedPlant)
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
