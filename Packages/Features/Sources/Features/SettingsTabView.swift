import Adapters
import DesignSystem
import SwiftUI

public struct SettingsTabView: View {
    @Bindable private var store: GardenStore

    @State private var editingKey: SecretKey?
    @State private var keyToDelete: SecretKey?
    @State private var testingKey: SecretKey?
    @State private var testFeedback: (isSuccess: Bool, message: String)?
    @State private var showingDeleteAllAlert = false

    public init(store: GardenStore) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    SaviaWaterHeader(mood: .bambooSanctuary) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("FUENTE DE BAMBÚ · PRIVACIDAD")
                                .font(SaviaTypography.micro)
                                .tracking(0.8)
                                .foregroundStyle(SaviaColor.onHeaderMuted)

                            Text("Ajustes")
                                .font(SaviaTypography.display)
                                .foregroundStyle(SaviaColor.onHeader)

                            Text("Tus datos viven en este iPhone · Ubicación ~1 km")
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.onHeaderMuted)
                        }
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                        Text("Claves de IA")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)

                        if let testFeedback {
                            SaviaBanner(
                                variant: testFeedback.isSuccess ? .tip : .danger,
                                title: testFeedback.isSuccess ? "Clave verificada" : "Error al verificar clave",
                                message: testFeedback.message
                            )
                        }

                        secretRow(
                            key: .plantNet,
                            title: "Pl@ntNet",
                            purpose: "Para identificar especies por foto"
                        )
                        secretRow(
                            key: .gemini,
                            title: "Gemini",
                            purpose: "Para fichas de cuidados y doctor de plantas"
                        )

                        Text("Las claves se guardan cifradas en el Llavero de tu iPhone.")
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                        Text("Notificaciones")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)

                        SaviaCard(isCompact: true) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                                SaviaToggle(
                                    "Aviso diario de riego",
                                    subtitle: "Un único resumen si hay plantas por regar hoy",
                                    isOn: Binding(
                                        get: { store.reminderSettings.isEnabled },
                                        set: { enabled in
                                            Task {
                                                await store.updateReminder(
                                                    isEnabled: enabled,
                                                    hour: store.reminderSettings.hour,
                                                    minute: store.reminderSettings.minute
                                                )
                                            }
                                        }
                                    )
                                )

                                if store.reminderSettings.isEnabled {
                                    DatePicker(
                                        "Hora del aviso",
                                        selection: reminderTimeBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .datePickerStyle(.compact)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                    .tint(SaviaColor.primary)
                                    .frame(minHeight: SaviaTouchTarget.minSize)
                                    .accessibilityLabel("Hora del aviso")

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: SaviaSpacing.xs) {
                                            ForEach([8, 9, 10, 20], id: \.self) { hour in
                                                let label = String(format: "%02d:00", hour)
                                                SaviaChip(
                                                    label,
                                                    icon: "clock",
                                                    isSelected: store.reminderSettings.hour == hour && store.reminderSettings.minute == 0
                                                ) {
                                                    Task {
                                                        await store.updateReminder(
                                                            isEnabled: true,
                                                            hour: hour,
                                                            minute: 0
                                                        )
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        if store.notificationPermissionDenied {
                            SaviaBanner(
                                variant: .warning,
                                title: "Permiso desactivado",
                                message: "Activa las notificaciones para Savia en los Ajustes del iPhone para recibir recordatorios diarios."
                            )
                        }
                    }

                    VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                        Text("Privacidad")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)

                        SaviaCard(isCompact: true) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                    Text("Ubicación aproximada (~1 km)")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Text("Redondeamos tus coordenadas antes de pedir el tiempo a Open-Meteo. Nunca enviamos tu ubicación a Pl@ntNet ni a Gemini.")
                                        .font(SaviaTypography.subhead)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }

                                ShareLink(
                                    item: (try? store.exportBackupJSON()) ?? "{}",
                                    preview: SharePreview("savia-copia.json")
                                ) {
                                    HStack(spacing: SaviaSpacing.sm) {
                                        Image(systemName: "square.and.arrow.up")
                                            .accessibilityHidden(true)
                                        Text("Exportar mis datos")
                                            .font(SaviaTypography.bodyStrong)
                                    }
                                    .foregroundStyle(SaviaColor.primary)
                                    .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
                                    .background(SaviaColor.surfaceSubtle, in: Capsule())
                                    .overlay {
                                        Capsule()
                                            .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                                    }
                                }

                                SaviaButton(
                                    "Borrar todos mis datos",
                                    variant: .destructive,
                                    icon: "trash",
                                    fullWidth: true
                                ) {
                                    showingDeleteAllAlert = true
                                }
                            }
                        }

                        Text("Savia 0.2.0 · Datos locales en este iPhone")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.textMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.bottom, SaviaSpacing.xl)
                }
            }
            .background(SaviaColor.bg)
            .ignoresSafeArea(edges: .top)
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .sheet(item: $editingKey) { key in
                SecretEditorSheet(store: store, key: key)
            }
            .alert(
                "¿Borrar clave de \(keyToDelete.map(displayName) ?? "")?",
                isPresented: Binding(
                    get: { keyToDelete != nil },
                    set: { if !$0 { keyToDelete = nil } }
                )
            ) {
                Button("Cancelar", role: .cancel) { keyToDelete = nil }
                Button("Borrar", role: .destructive) {
                    if let key = keyToDelete {
                        Task { await store.deleteSecret(for: key) }
                    }
                    keyToDelete = nil
                }
            } message: {
                Text("Se eliminará del Llavero de tu iPhone.")
            }
            .alert(
                "¿Borrar todos tus datos?",
                isPresented: $showingDeleteAllAlert
            ) {
                Button("Cancelar", role: .cancel) {}
                Button("Borrar todo", role: .destructive) {
                    Task { await store.deleteAllData(includeSecrets: false) }
                }
            } message: {
                Text("Se borrarán tu casa, estancias, plantas, fotos y diagnósticos de este iPhone. Esta acción no se puede deshacer.")
            }
        }
    }

    private func secretRow(key: SecretKey, title: String, purpose: String) -> some View {
        let suffix = store.suffix(for: key)
        let spokenSuffix = suffix.map { $0.map(String.init).joined(separator: " ") } ?? ""

        return SaviaCard {
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                HStack(alignment: .top, spacing: SaviaSpacing.md) {
                    Image(systemName: "key.fill")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.primary)
                        .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                        .background(
                            SaviaColor.surfaceSubtle,
                            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        HStack {
                            Text(title)
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Spacer()
                            SaviaBadge(
                                suffix == nil ? "Sin configurar" : "Activa",
                                tone: suffix == nil ? .neutral : .primary
                            )
                        }
                        if let suffix {
                            Text("•••• •••• \(suffix)")
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                        Text(purpose)
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    suffix == nil
                        ? "\(title), sin configurar"
                        : "\(title), activa, terminada en \(spokenSuffix)"
                )

                HStack(spacing: SaviaSpacing.sm) {
                    SaviaButton(
                        suffix == nil ? "Configurar" : "Cambiar",
                        variant: .secondary,
                        size: .compact
                    ) {
                        editingKey = key
                    }
                    if suffix != nil {
                        SaviaButton(
                            testingKey == key ? "Probando..." : "Probar",
                            variant: .ghost,
                            size: .compact,
                            icon: "checkmark.shield"
                        ) {
                            Task { await testSecret(for: key, title: title) }
                        }
                        .disabled(testingKey != nil)

                        SaviaButton(
                            "Borrar",
                            variant: .destructive,
                            size: .compact,
                            icon: "trash"
                        ) {
                            keyToDelete = key
                        }
                    }
                }
            }
        }
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: {
                var components = Calendar.current.dateComponents([.year, .month, .day], from: Date())
                components.hour = store.reminderSettings.hour
                components.minute = store.reminderSettings.minute
                return Calendar.current.date(from: components) ?? Date()
            },
            set: { newDate in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                let hour = parts.hour ?? store.reminderSettings.hour
                let minute = parts.minute ?? store.reminderSettings.minute
                Task {
                    await store.updateReminder(isEnabled: true, hour: hour, minute: minute)
                }
            }
        )
    }

    private func testSecret(for key: SecretKey, title: String) async {
        testingKey = key
        testFeedback = nil
        defer { testingKey = nil }
        do {
            try await store.validateSavedSecret(for: key)
            testFeedback = (true, "\(title): la clave responde correctamente.")
        } catch {
            testFeedback = (false, GardenStore.userMessage(for: error))
        }
    }

    private func displayName(for key: SecretKey) -> String {
        switch key {
        case .plantNet: "Pl@ntNet"
        case .gemini: "Gemini"
        }
    }
}

extension SecretKey: @retroactive Identifiable {
    public var id: String { rawValue }
}

private struct SecretEditorSheet: View {
    let store: GardenStore
    let key: SecretKey

    @Environment(\.dismiss) private var dismiss

    @State private var value: String = ""
    @State private var isValidating = false
    @State private var errorMessage: String?

    private var title: String {
        switch key {
        case .plantNet: "Clave de Pl@ntNet"
        case .gemini: "Clave de Gemini"
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        if let errorMessage {
                            SaviaBanner(
                                variant: .danger,
                                title: "Clave no válida",
                                message: errorMessage
                            )
                        }

                        Text("Pega tu clave personal. La comprobaremos antes de guardarla cifrada en el Llavero de tu iPhone.")
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)

                        SecureField("Pega tu clave aquí", text: $value)
                            .font(SaviaTypography.body)
                            .autocorrectionDisabled()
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
                            .accessibilityLabel("Campo para \(title)")
                    }
                    .padding(SaviaSpacing.lg)
                }
                .scrollDismissesKeyboard(.interactively)

                VStack(spacing: 0) {
                    Divider()
                    SaviaButton(
                        isValidating ? "Validando clave..." : "Validar y guardar clave",
                        icon: "checkmark.shield",
                        fullWidth: true
                    ) {
                        Task { await save() }
                    }
                    .disabled(isValidating)
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                }
                .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
        }
    }

    private func save() async {
        isValidating = true
        defer { isValidating = false }
        errorMessage = nil
        do {
            try await store.saveSecret(value, for: key)
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
