import DesignSystem
import Domain
import SwiftUI

/// Hoja para ver, editar, añadir o borrar el histórico de riegos y feedback de una planta (@REQ-102).
struct WateringHistorySheet: View {
    @Bindable var store: GardenStore
    let plantID: UUID
    let plantName: String

    @Environment(\.dismiss) private var dismiss
    @State private var eventToEdit: WateringHistoryEvent?
    @State private var showingAddEvent = false

    private var plant: Plant? {
        store.plants.first { $0.id == plantID }
    }

    private var history: [WateringHistoryEvent] {
        store.wateringHistory(for: plantID)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    if let plant, plant.lastWateredAt != nil {
                        SaviaCard(isCompact: true) {
                            HStack(spacing: SaviaSpacing.md) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("¿Te equivocaste al marcar un riego?")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Text("Al borrar o editar un riego se recalcula automáticamente la próxima fecha.")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                SaviaButton("Deshacer último", variant: .secondary, size: .compact, icon: "arrow.uturn.backward") {
                                    Task {
                                        try? await store.undoLastWatering(plantID: plantID)
                                    }
                                }
                                .accessibilityLabel("Deshacer último riego de \(plantName)")
                            }
                        }
                    }

                    if history.isEmpty {
                        SaviaEmptyState(
                            icon: "clock.arrow.circlepath",
                            title: "Sin registros en el histórico",
                            message: "Aquí aparecerán tus riegos, revisiones de sustrato y feedback para que puedas editarlos o borrarlos.",
                            actionTitle: "Añadir riego manual"
                        ) {
                            showingAddEvent = true
                        }
                    } else {
                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Registros · \(history.count)")
                                .font(SaviaTypography.headline)
                                .foregroundStyle(SaviaColor.text)

                            ForEach(history) { event in
                                historyRow(event)
                            }
                        }
                    }
                }
                .padding(SaviaSpacing.lg)
            }
            .background(SaviaColor.bg)
            .navigationTitle("Histórico · \(plantName)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddEvent = true
                    } label: {
                        Label("Añadir registro", systemImage: "plus")
                    }
                    .accessibilityLabel("Añadir riego manual")
                }
            }
            .sheet(item: $eventToEdit) { event in
                WateringEventEditorSheet(
                    store: store,
                    plantID: plantID,
                    existingEvent: event
                )
            }
            .sheet(isPresented: $showingAddEvent) {
                WateringEventEditorSheet(
                    store: store,
                    plantID: plantID,
                    existingEvent: nil
                )
            }
        }
    }

    private func historyRow(_ event: WateringHistoryEvent) -> some View {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short

        return SaviaCard(isCompact: true) {
            HStack(spacing: SaviaSpacing.sm) {
                Image(systemName: event.kind.sfSymbol)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(event.kind == .watered ? SaviaColor.water : SaviaColor.primary)
                    .frame(width: 32, height: 32)
                    .background(
                        (event.kind == .watered ? SaviaColor.waterTint : SaviaColor.primaryTint),
                        in: Circle()
                    )
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(event.kind.displayTitle)
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.text)
                    HStack(spacing: SaviaSpacing.xs) {
                        Text(formatter.string(from: event.date))
                        if let ml = event.amountMilliliters {
                            Text("· \(ml) ml")
                        }
                    }
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.textMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    eventToEdit = event
                } label: {
                    Image(systemName: "pencil")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.primary)
                        .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Editar registro \(event.kind.displayTitle)")

                Button {
                    Task {
                        try? await store.deleteWateringEvent(id: event.id, plantID: plantID)
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.danger)
                        .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Borrar registro \(event.kind.displayTitle)")
            }
        }
    }
}

private struct WateringEventEditorSheet: View {
    let store: GardenStore
    let plantID: UUID
    let existingEvent: WateringHistoryEvent?

    @Environment(\.dismiss) private var dismiss

    @State private var date: Date
    @State private var kind: WateringEventKind
    @State private var amountMilliliters: Int

    init(store: GardenStore, plantID: UUID, existingEvent: WateringHistoryEvent?) {
        self.store = store
        self.plantID = plantID
        self.existingEvent = existingEvent
        _date = State(initialValue: existingEvent?.date ?? Date())
        _kind = State(initialValue: existingEvent?.kind ?? .watered)
        _amountMilliliters = State(initialValue: existingEvent?.amountMilliliters ?? 250)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Tipo de registro")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: SaviaSpacing.xs) {
                                    ForEach(WateringEventKind.allCases, id: \.self) { option in
                                        SaviaChip(
                                            option.displayTitle,
                                            icon: option.sfSymbol,
                                            isSelected: kind == option
                                        ) {
                                            kind = option
                                        }
                                    }
                                }
                            }
                        }

                        SaviaCard(isCompact: true) {
                            DatePicker(
                                "Fecha y hora",
                                selection: $date,
                                in: ...Date(),
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                            .accessibilityLabel("Fecha del registro")
                        }

                        if kind == .watered {
                            SaviaCard(isCompact: true) {
                                HStack {
                                    Text("Cantidad de agua")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Spacer()
                                    Button {
                                        amountMilliliters = max(20, amountMilliliters - 25)
                                    } label: {
                                        Image(systemName: "minus")
                                            .font(SaviaTypography.bodyStrong)
                                            .foregroundStyle(SaviaColor.text)
                                            .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                                            .background(SaviaColor.surfaceSubtle, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Reducir mililitros")

                                    Text("\(amountMilliliters) ml")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                        .monospacedDigit()
                                        .frame(minWidth: 68)

                                    Button {
                                        amountMilliliters = min(2000, amountMilliliters + 25)
                                    } label: {
                                        Image(systemName: "plus")
                                            .font(SaviaTypography.bodyStrong)
                                            .foregroundStyle(SaviaColor.text)
                                            .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                                            .background(SaviaColor.surfaceSubtle, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Aumentar mililitros")
                                }
                            }
                        }

                        if let existingEvent {
                            SaviaButton("Borrar este registro", variant: .destructive, icon: "trash", fullWidth: true) {
                                Task {
                                    try? await store.deleteWateringEvent(id: existingEvent.id, plantID: plantID)
                                    dismiss()
                                }
                            }
                        }
                    }
                    .padding(SaviaSpacing.lg)
                }

                VStack(spacing: 0) {
                    Divider()
                    SaviaButton("Guardar registro", icon: "checkmark", fullWidth: true) {
                        Task { await save() }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                }
                .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle(existingEvent == nil ? "Añadir riego" : "Editar registro")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func save() async {
        if let existingEvent {
            let updated = WateringHistoryEvent(
                id: existingEvent.id,
                plantID: plantID,
                date: date,
                kind: kind,
                amountMilliliters: kind == .watered ? amountMilliliters : nil,
                intervalDaysUsed: kind == .watered ? existingEvent.intervalDaysUsed : nil
            )
            try? await store.updateWateringEvent(updated)
        } else {
            try? await store.addManualWateringEvent(
                plantID: plantID,
                date: date,
                kind: kind,
                amountMilliliters: kind == .watered ? amountMilliliters : nil
            )
        }
        dismiss()
    }
}
