import DesignSystem
import Domain
import Observation
import SwiftUI

/// Borrador aislado para el nombre de la estancia: evita re-evaluar todo el formulario
/// (cálculo de luz, tarjetas y chips) en cada pulsación del teclado.
@MainActor
@Observable
private final class RoomNameDraft {
    var name: String
    init(name: String) {
        self.name = name
    }
}

private struct RoomNameFieldSection: View {
    @Bindable var draft: RoomNameDraft

    var body: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Nombre de la estancia")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
            TextField("Por ejemplo, Salón o Terraza", text: $draft.name)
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
                .accessibilityLabel("Nombre de la estancia")
        }
    }
}

struct RoomFormSheet: View {
    let store: GardenStore
    let existingRoom: Room?

    @Environment(\.dismiss) private var dismiss

    @State private var nameDraft: RoomNameDraft
    @State private var placement: RoomPlacement
    @State private var skyObstruction: SkyObstruction
    @State private var orientation: Orientation
    @State private var measuredHeadingDegrees: Double?
    @State private var isMeasuringCompass = false
    @State private var compassMessage: String?
    @State private var hasHeating: Bool
    @State private var heatingTemperature: Double
    @State private var hasAirConditioning: Bool
    @State private var hasHeatPump: Bool
    @State private var coolingTemperature: Double
    @State private var hasRetractableAwning: Bool
    @State private var isAwningDeployed: Bool
    @State private var shadedByRoomID: UUID?
    @State private var hasOpenableWindow: Bool
    @State private var perceivedHumidity: PerceivedHumidity
    @State private var errorMessage: String?
    @State private var showingDeleteDialog = false
    @State private var showingAddPlant = false

    init(store: GardenStore, existingRoom: Room?) {
        self.store = store
        self.existingRoom = existingRoom
        _nameDraft = State(initialValue: RoomNameDraft(name: existingRoom?.name ?? ""))
        _placement = State(initialValue: existingRoom?.placement ?? .indoor)
        _skyObstruction = State(initialValue: existingRoom?.skyObstruction ?? .streetOrBuildings)
        _orientation = State(initialValue: existingRoom?.orientation ?? .unknown)
        _hasHeating = State(initialValue: existingRoom?.hasHeating ?? false)
        _heatingTemperature = State(initialValue: existingRoom?.heatingTemperatureCelsius ?? Room.defaultHeatingTemperatureCelsius)
        _hasAirConditioning = State(initialValue: existingRoom?.hasAirConditioning ?? false)
        _hasHeatPump = State(initialValue: existingRoom?.hasHeatPump ?? false)
        _coolingTemperature = State(initialValue: existingRoom?.coolingTemperatureCelsius ?? Room.defaultCoolingTemperatureCelsius)
        _hasRetractableAwning = State(initialValue: existingRoom?.hasRetractableAwning ?? false)
        _isAwningDeployed = State(initialValue: existingRoom?.isAwningDeployed ?? false)
        _shadedByRoomID = State(initialValue: existingRoom?.shadedByRoomID)
        _hasOpenableWindow = State(initialValue: existingRoom?.hasOpenableWindow ?? false)
        _perceivedHumidity = State(initialValue: existingRoom?.perceivedHumidity ?? .unspecified)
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

                        RoomNameFieldSection(draft: nameDraft)

                        if let existingRoom {
                            let count = store.plantCount(in: existingRoom.id)
                            let subtitle = count == 0
                                ? "Aún no hay plantas en esta estancia"
                                : (count == 1 ? "1 planta en esta estancia" : "\(count) plantas en esta estancia")
                            SaviaCard(isCompact: true) {
                                HStack(spacing: SaviaSpacing.md) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Plantas aquí")
                                            .font(SaviaTypography.bodyStrong)
                                            .foregroundStyle(SaviaColor.text)
                                        Text(subtitle)
                                            .font(SaviaTypography.caption)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    SaviaButton("Añadir planta", variant: .secondary, size: .compact, icon: "plus") {
                                        showingAddPlant = true
                                    }
                                    .accessibilityLabel("Añadir planta en \(existingRoom.name)")
                                }
                            }
                        }

                        placementSection
                        orientationSection
                        skyObstructionSection
                        awningSection
                        if placement == .indoor {
                            indoorClimateSection
                            indoorHumiditySection
                        } else {
                            SaviaBanner(
                                variant: .info,
                                title: "Humedad y clima automáticos",
                                message: "En estancias exteriores usamos la humedad, temperatura y lluvia del tiempo de tu zona.",
                                icon: "cloud.sun"
                            )
                        }

                        if existingRoom != nil {
                            SaviaButton(
                                "Borrar estancia",
                                variant: .destructive,
                                icon: "trash",
                                fullWidth: true
                            ) {
                                showingDeleteDialog = true
                            }
                        }
                    }
                    .padding(SaviaSpacing.lg)
                }
                .scrollDismissesKeyboard(.interactively)

                VStack(spacing: 0) {
                    Divider()
                    SaviaButton(
                        existingRoom == nil ? "Guardar estancia" : "Guardar cambios",
                        icon: "checkmark",
                        fullWidth: true
                    ) {
                        Task { await saveRoom() }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                }
                .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle(existingRoom == nil ? "Añadir estancia" : "Editar estancia")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            .sheet(isPresented: $showingAddPlant) {
                if let existingRoom {
                    AddPlantSheet(store: store, defaultRoomID: existingRoom.id)
                }
            }
            .confirmationDialog(
                deleteDialogTitle,
                isPresented: $showingDeleteDialog,
                titleVisibility: .visible
            ) {
                if let existingRoom {
                    let count = store.plantCount(in: existingRoom.id)
                    let otherRooms = store.rooms.filter { $0.id != existingRoom.id }
                    if count == 0 {
                        Button("Borrar estancia", role: .destructive) {
                            Task { await deleteRoom(existingRoom, strategy: .deletePlants) }
                        }
                    } else {
                        ForEach(otherRooms) { target in
                            Button("Mover sus plantas a \(target.name) y borrar") {
                                Task { await deleteRoom(existingRoom, strategy: .movePlants(toRoom: target.id)) }
                            }
                        }
                        Button("Borrar estancia y sus plantas", role: .destructive) {
                            Task { await deleteRoom(existingRoom, strategy: .deletePlants) }
                        }
                    }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text(deleteDialogMessage)
            }
        }
    }

    private var placementSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("¿Es interior o exterior?")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
            HStack(spacing: SaviaSpacing.sm) {
                ForEach(RoomPlacement.allCases, id: \.self) { option in
                    SaviaChip(
                        option.displayName,
                        icon: option == .outdoor ? "sun.max" : "house",
                        isSelected: placement == option
                    ) {
                        placement = option
                        if existingRoom == nil && option == .outdoor {
                            skyObstruction = .openSky
                        }
                        if option == .outdoor {
                            perceivedHumidity = .unspecified
                        }
                    }
                }
            }
        }
    }

    private var orientationSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Orientación")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            Text("Ponte mirando hacia la ventana o hacia afuera y pulsa el botón para detectar la orientación con la brújula.")
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)

            SaviaButton(
                isMeasuringCompass ? "Midiendo..." : "Medir con la brújula",
                variant: .secondary,
                icon: "location.north.circle",
                fullWidth: true
            ) {
                Task { await measureCompass() }
            }
            .disabled(isMeasuringCompass)

            if let compassMessage {
                SaviaBanner(
                    variant: measuredHeadingDegrees == nil ? .warning : .tip,
                    title: measuredHeadingDegrees == nil ? "Brújula" : "Orientación detectada",
                    message: compassMessage,
                    icon: "safari"
                )
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: SaviaSpacing.xs) {
                    ForEach(Orientation.allCases, id: \.self) { option in
                        SaviaChip(
                            option.displayName,
                            icon: "safari",
                            isSelected: orientation == option
                        ) {
                            orientation = option
                        }
                        .accessibilityLabel("Orientación: \(option.displayName)")
                    }
                }
            }
        }
    }

    private var skyObstructionSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Despeje del cielo")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            Text("Calculamos la luz automáticamente según tu ubicación, la orientación y la época del año.")
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)

            ForEach(SkyObstruction.allCases, id: \.self) { option in
                Button {
                    skyObstruction = option
                } label: {
                    SaviaCard(isSelected: skyObstruction == option, isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            HStack {
                                Text(option.displayName)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Spacer()
                                if skyObstruction == option {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SaviaColor.primary)
                                        .accessibilityHidden(true)
                                }
                            }
                            Text(option.helpExplanation)
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Despeje del cielo: \(option.displayName). \(option.helpExplanation)")
                    .accessibilityAddTraits(skyObstruction == option ? [.isSelected] : [])
                }
                .buttonStyle(.plain)
            }

            if let previewLight = estimatedBaselineLight {
                SaviaBadge(
                    "Luz estimada ahora: \(previewLight.displayName)",
                    tone: .primary,
                    icon: "sun.max"
                )
            }
        }
    }

    private var indoorClimateSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Ambiente interior")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            Text("La calefacción solo cuenta si la máxima exterior baja de 16 °C y el aire si supera los 27 °C.")
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)

            SaviaCard(isCompact: true) {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    SaviaToggle("Calefacción", isOn: $hasHeating)
                    Divider()
                    SaviaToggle("Aire acondicionado", isOn: $hasAirConditioning)
                    Divider()
                    SaviaToggle(
                        "Bomba de frío/calor (split)",
                        subtitle: "Calienta en invierno y enfría en verano",
                        isOn: $hasHeatPump
                    )

                    if hasHeating || hasHeatPump {
                        temperatureRow(
                            label: "Temperatura calefacción",
                            value: $heatingTemperature,
                            range: Room.minHeatingTemperatureCelsius...Room.maxHeatingTemperatureCelsius,
                            decreaseLabel: "Bajar temperatura de calefacción",
                            increaseLabel: "Subir temperatura de calefacción"
                        )
                    }

                    if hasAirConditioning || hasHeatPump {
                        temperatureRow(
                            label: "Temperatura aire",
                            value: $coolingTemperature,
                            range: Room.minCoolingTemperatureCelsius...Room.maxCoolingTemperatureCelsius,
                            decreaseLabel: "Bajar temperatura de aire acondicionado",
                            increaseLabel: "Subir temperatura de aire acondicionado"
                        )
                    }

                    Divider()

                    SaviaToggle("Ventana que se puede abrir", isOn: $hasOpenableWindow)
                }
            }
        }
    }

    private var awningSection: some View {
        let awningParents = store.rooms.filter {
            $0.hasRetractableAwning && $0.id != existingRoom?.id
        }
        return VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Toldo y sombra")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            SaviaCard(isCompact: true) {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    SaviaToggle("Tiene toldo retráctil", isOn: $hasRetractableAwning)
                    if hasRetractableAwning {
                        SaviaToggle(
                            "Toldo bajado ahora",
                            subtitle: "Reduce el sol directo y protege las hojas",
                            isOn: $isAwningDeployed
                        )
                    }

                    if placement == .indoor && !awningParents.isEmpty {
                        Divider()
                        Text("¿Recibe sombra del toldo de otra estancia?")
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: SaviaSpacing.xs) {
                                SaviaChip("Ninguna", isSelected: shadedByRoomID == nil) {
                                    shadedByRoomID = nil
                                }
                                ForEach(awningParents) { parent in
                                    SaviaChip(
                                        parent.name,
                                        icon: "sun.haze",
                                        isSelected: shadedByRoomID == parent.id
                                    ) {
                                        shadedByRoomID = parent.id
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func temperatureRow(
        label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        decreaseLabel: String,
        increaseLabel: String
    ) -> some View {
        HStack(spacing: SaviaSpacing.sm) {
            Text(label)
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)
            Spacer()
            Button {
                value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1)
            } label: {
                Image(systemName: "minus")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(SaviaColor.surfaceSubtle, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(decreaseLabel)

            Text("\(Int(value.wrappedValue.rounded())) °C")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
                .monospacedDigit()
                .frame(minWidth: 48)
                .accessibilityLabel("\(label): \(Int(value.wrappedValue.rounded())) grados")

            Button {
                value.wrappedValue = min(range.upperBound, value.wrappedValue + 1)
            } label: {
                Image(systemName: "plus")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(SaviaColor.surfaceSubtle, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(increaseLabel)
        }
    }

    private var indoorHumiditySection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Humedad percibida (opcional)")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: SaviaSpacing.xs) {
                    ForEach(PerceivedHumidity.allCases, id: \.self) { option in
                        SaviaChip(
                            option.displayName,
                            icon: "humidity",
                            isSelected: perceivedHumidity == option
                        ) {
                            perceivedHumidity = option
                        }
                    }
                }
            }
        }
    }

    private var estimatedBaselineLight: LightLevel? {
        guard let previewRoom = try? Room(
            name: "Vista previa",
            placement: placement,
            orientation: orientation,
            skyObstruction: skyObstruction,
            hasRetractableAwning: hasRetractableAwning,
            isAwningDeployed: isAwningDeployed,
            shadedByRoomID: placement == .outdoor ? nil : shadedByRoomID
        ) else { return nil }
        return store.baselineLight(for: previewRoom)
    }

    private func measureCompass() async {
        isMeasuringCompass = true
        defer { isMeasuringCompass = false }
        compassMessage = nil
        measuredHeadingDegrees = nil
        do {
            let degrees = try await store.measureCompassHeading()
            let detected = Orientation.fromHeadingDegrees(degrees)
            measuredHeadingDegrees = degrees
            orientation = detected
            compassMessage = "\(detected.displayName) (\(Int(degrees.rounded()))°)"
        } catch {
            compassMessage = GardenStore.userMessage(for: error)
        }
    }

    private var deleteDialogTitle: String {
        guard let existingRoom else { return "Borrar estancia" }
        return "¿Borrar \(existingRoom.name)?"
    }

    private var deleteDialogMessage: String {
        guard let existingRoom else { return "" }
        let count = store.plantCount(in: existingRoom.id)
        if count == 0 {
            return "Esta estancia no tiene plantas."
        }
        let plantsText = count == 1 ? "1 planta" : "\(count) plantas"
        return "Se borrará \(plantsText). Esta acción no se puede deshacer"
    }

    private func saveRoom() async {
        errorMessage = nil
        do {
            let room = try Room(
                id: existingRoom?.id ?? UUID(),
                name: nameDraft.name,
                placement: placement,
                orientation: orientation,
                skyObstruction: skyObstruction,
                hasAirConditioning: placement == .outdoor ? false : hasAirConditioning,
                hasHeating: placement == .outdoor ? false : hasHeating,
                hasHeatPump: placement == .outdoor ? false : hasHeatPump,
                hasRetractableAwning: hasRetractableAwning,
                isAwningDeployed: hasRetractableAwning ? isAwningDeployed : false,
                shadedByRoomID: placement == .outdoor ? nil : shadedByRoomID,
                heatingTemperatureCelsius: heatingTemperature,
                coolingTemperatureCelsius: coolingTemperature,
                hasOpenableWindow: placement == .outdoor ? false : hasOpenableWindow,
                perceivedHumidity: placement == .outdoor ? .unspecified : perceivedHumidity
            )
            if existingRoom == nil {
                try await store.addRoom(room)
            } else {
                try await store.updateRoom(room)
            }
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func deleteRoom(_ room: Room, strategy: RoomDeletionStrategy) async {
        do {
            try await store.deleteRoom(id: room.id, strategy: strategy)
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
