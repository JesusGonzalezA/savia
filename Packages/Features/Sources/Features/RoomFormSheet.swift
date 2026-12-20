import DesignSystem
import Domain
import SwiftUI

struct RoomFormSheet: View {
    let store: GardenStore
    let existingRoom: Room?

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var placement: RoomPlacement
    @State private var lightLevel: LightLevel
    @State private var orientation: Orientation
    @State private var hasHeating: Bool
    @State private var hasAirConditioning: Bool
    @State private var hasOpenableWindow: Bool
    @State private var perceivedHumidity: PerceivedHumidity
    @State private var errorMessage: String?

    @State private var showingDeleteDialog = false

    init(store: GardenStore, existingRoom: Room?) {
        self.store = store
        self.existingRoom = existingRoom
        _name = State(initialValue: existingRoom?.name ?? "")
        _placement = State(initialValue: existingRoom?.placement ?? .indoor)
        _lightLevel = State(initialValue: existingRoom?.lightLevel ?? .medium)
        _orientation = State(initialValue: existingRoom?.orientation ?? .unknown)
        _hasHeating = State(initialValue: existingRoom?.hasHeating ?? false)
        _hasAirConditioning = State(initialValue: existingRoom?.hasAirConditioning ?? false)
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

                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Nombre de la estancia")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                        TextField("Por ejemplo, Salón o Terraza", text: $name)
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
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Nivel de luz")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)

                        ForEach(LightLevel.allCases, id: \.self) { level in
                            Button {
                                lightLevel = level
                            } label: {
                                SaviaCard(isSelected: lightLevel == level, isCompact: true) {
                                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                        HStack {
                                            Text(level.shortName)
                                                .font(SaviaTypography.bodyStrong)
                                                .foregroundStyle(SaviaColor.text)
                                            Spacer()
                                            if lightLevel == level {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(SaviaColor.primary)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                        Text(level.helpExplanation)
                                            .font(SaviaTypography.subhead)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(lightLevel == level ? [.isSelected] : [])
                            .accessibilityLabel("Nivel de luz: \(level.shortName). \(level.helpExplanation)")
                        }
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Orientación")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)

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

                    if placement == .indoor {
                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Ambiente interior")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)

                            SaviaCard(isCompact: true) {
                                VStack(spacing: SaviaSpacing.xs) {
                                    SaviaToggle("Calefacción", isOn: $hasHeating)
                                    SaviaToggle("Aire acondicionado", isOn: $hasAirConditioning)
                                    SaviaToggle("Ventana que se puede abrir", isOn: $hasOpenableWindow)
                                }
                            }
                        }
                    }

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
                name: name,
                placement: placement,
                lightLevel: lightLevel,
                orientation: orientation,
                hasAirConditioning: placement == .outdoor ? false : hasAirConditioning,
                hasHeating: placement == .outdoor ? false : hasHeating,
                hasOpenableWindow: placement == .outdoor ? false : hasOpenableWindow,
                perceivedHumidity: perceivedHumidity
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
