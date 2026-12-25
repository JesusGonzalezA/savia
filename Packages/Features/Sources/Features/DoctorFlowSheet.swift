import DesignSystem
import Domain
import SwiftUI
#if os(iOS)
import PhotosUI
#endif

public struct DoctorFlowSheet: View {
    let store: GardenStore
    let plant: Plant

    @Environment(\.dismiss) private var dismiss

    @State private var step = 1
    @State private var selectedSymptoms: Set<PlantSymptom> = []
    @State private var note = ""
    @State private var photoSlots: [Int: Data] = [:]
    @State private var isAnalyzing = false
    @State private var errorMessage: String?

    @State private var diagnosisResult: DiagnosisResult?
    @State private var initialSanitizedPhoto: Data?
    @State private var applyWateringAdjustment = true
    @State private var followUpDays = 5
    #if os(iOS)
    @State private var galleryItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var cameraInitialStepIndex = 0
    @State private var previewingSlotIndex: Int?
    @State private var cameraNotice: String?
    #endif

    private let slotDefinitions: [(index: Int, shortTitle: String, title: String, hint: String, instruction: String, optional: Bool)] = [
        (0, "General", "Plano general", "Planta entera, maceta y luz de la estancia", "Aléjate 1 metro: que se vea toda la planta, la maceta y la luz natural.", false),
        (1, "Hoja", "Hoja de cerca", "Enfoca las manchas o el envés afectado", "Acércate a 15 cm de una hoja con manchas, bichitos o amarilleo.", false),
        (2, "Tierra", "Tierra y tallos", "Base del tallo y estado del sustrato", "Apunta a la base del tallo y el sustrato (puedes saltarla si no hace falta).", true),
    ]

    public init(store: GardenStore, plant: Plant) {
        self.store = store
        self.plant = plant
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SaviaStepper(currentStep: step, totalSteps: 4, stepTitle: stepTitle)
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.md)
                    .background(SaviaColor.bg)

                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        if let errorMessage {
                            SaviaBanner(
                                variant: .danger,
                                title: "Ha ocurrido un problema",
                                message: errorMessage
                            )
                            if step == 2 {
                                SaviaButton("Reintentar", variant: .secondary, size: .compact, icon: "arrow.clockwise") {
                                    Task { await runAnalysis() }
                                }
                            }
                        }

                        switch step {
                        case 1: symptomsStep
                        case 2: photosStep
                        case 3: diagnosisStep
                        default: followUpStep
                        }
                    }
                    .padding(SaviaSpacing.lg)
                }
                .scrollDismissesKeyboard(.interactively)

                bottomBar
            }
            .background(SaviaColor.bg)
            .navigationTitle("Doctor · \(store.displayName(forPlantID: plant.id))")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            #if os(iOS)
            .onChange(of: galleryItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        let normalized = await Task.detached(priority: .userInitiated) {
                            PhotoNormalizer.normalizeToJPEG(data)
                        }.value
                        assignPhoto(normalized)
                    }
                    galleryItem = nil
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                GuidedDoctorCameraView(
                    steps: guidedCameraSteps,
                    capturedPhotos: $photoSlots,
                    initialStepIndex: cameraInitialStepIndex
                )
            }
            .sheet(
                isPresented: Binding(
                    get: { previewingSlotIndex != nil },
                    set: { if !$0 { previewingSlotIndex = nil } }
                )
            ) {
                if let index = previewingSlotIndex,
                   let data = photoSlots[index],
                   let slot = slotDefinitions.first(where: { $0.index == index }) {
                    DoctorPhotoLightboxSheet(
                        title: slot.title,
                        hint: slot.hint,
                        photoData: data,
                        onRetake: {
                            previewingSlotIndex = nil
                            openGuidedCamera(startingAt: index)
                        },
                        onDelete: {
                            photoSlots.removeValue(forKey: index)
                            previewingSlotIndex = nil
                        }
                    )
                }
            }
            #endif
        }
    }

    private var stepTitle: String {
        switch step {
        case 1: "Síntomas"
        case 2: "Fotos"
        case 3: "Diagnóstico"
        default: "Seguimiento"
        }
    }

    // MARK: - Paso 1: Síntomas

    private var symptomsStep: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
            Text("¿Qué síntomas ves?")
                .font(SaviaTypography.title)
                .foregroundStyle(SaviaColor.text)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                spacing: SaviaSpacing.sm
            ) {
                ForEach(PlantSymptom.allCases, id: \.self) { symptom in
                    SaviaSymptomTile(
                        title: symptom.title,
                        hint: symptom.hint,
                        icon: symptom.icon,
                        isSelected: selectedSymptoms.contains(symptom)
                    ) {
                        if selectedSymptoms.contains(symptom) {
                            selectedSymptoms.remove(symptom)
                        } else {
                            selectedSymptoms.insert(symptom)
                        }
                        errorMessage = nil
                    }
                }
            }

            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Nota opcional")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                TextField("Ej. Desde hace 4 días tras regar", text: $note)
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
                    .accessibilityLabel("Nota opcional")
            }
        }
    }

    // MARK: - Paso 2: Fotos

    #if os(iOS)
    private var guidedCameraSteps: [GuidedPhotoStep] {
        slotDefinitions.map { slot in
            let style: GuidedPhotoStep.ReticleStyle = switch slot.index {
            case 0: .fullPlant
            case 1: .leafMacro
            default: .soilBase
            }
            return GuidedPhotoStep(
                id: slot.index,
                shortTitle: slot.shortTitle,
                title: slot.title,
                instruction: slot.instruction,
                isOptional: slot.optional,
                reticleStyle: style
            )
        }
    }

    private func openGuidedCamera(startingAt index: Int? = nil) {
        cameraNotice = nil
        let target = index ?? slotDefinitions.first(where: { photoSlots[$0.index] == nil })?.index ?? 0
        switch CameraAvailability.status() {
        case .available:
            cameraInitialStepIndex = target
            showingCamera = true
        case .denied:
            cameraNotice = "Activa el permiso de cámara para Savia en los Ajustes del iPhone o elige una foto de galería."
        case .unavailable:
            cameraNotice = "Este dispositivo no tiene cámara disponible. Elige una foto de galería."
        }
    }
    #endif

    private var photosStep: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                Text("Haz las fotos en una sola sesión")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.text)
                Text("Abre la cámara una sola vez: te guiaremos foto a foto y podrás ver o repetir cualquiera antes de analizar.")
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(SaviaColor.textMuted)
            }

            #if os(iOS)
            if let cameraNotice {
                SaviaBanner(
                    variant: .warning,
                    title: "Cámara no disponible",
                    message: cameraNotice,
                    icon: "camera.badge.ellipsis"
                )
            }

            SaviaButton(
                photoSlots.isEmpty ? "Abrir cámara guiada" : (photoSlots.count < 3 ? "Completar fotos con cámara" : "Revisar o repetir en cámara"),
                icon: "camera.viewfinder",
                fullWidth: true
            ) {
                openGuidedCamera()
            }

            if photoSlots.count < 3 {
                PhotosPicker(selection: $galleryItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: SaviaSpacing.sm) {
                        Image(systemName: "photo.on.rectangle")
                            .accessibilityHidden(true)
                        Text("Elegir foto de galería")
                            .font(SaviaTypography.bodyStrong)
                    }
                    .foregroundStyle(SaviaColor.text)
                    .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.buttonHeight)
                    .background(SaviaColor.surfaceSubtle, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                    }
                }
            }
            #endif

            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                ForEach(slotDefinitions, id: \.index) { slot in
                    doctorPhotoCard(slot: slot)
                }
            }

            SaviaBanner(
                variant: .info,
                title: "Privacidad de tus fotos",
                message: "Eliminamos los metadatos EXIF y la ubicación GPS de cada foto antes de enviarla.",
                icon: "lock.shield.fill"
            )
        }
    }

    private func doctorPhotoCard(
        slot: (index: Int, shortTitle: String, title: String, hint: String, instruction: String, optional: Bool)
    ) -> some View {
        let data = photoSlots[slot.index]

        return SaviaCard(isSelected: data != nil, isCompact: true) {
            HStack(spacing: SaviaSpacing.md) {
                Button {
                    if data != nil {
                        #if os(iOS)
                        previewingSlotIndex = slot.index
                        #endif
                    } else if store.isUITestMode {
                        photoSlots[slot.index] = makeSampleJPEG(tag: UInt8(slot.index + 1))
                        errorMessage = nil
                    } else {
                        #if os(iOS)
                        openGuidedCamera(startingAt: slot.index)
                        #else
                        photoSlots[slot.index] = makeSampleJPEG(tag: UInt8(slot.index + 1))
                        #endif
                    }
                } label: {
                    HStack(spacing: SaviaSpacing.md) {
                        photoThumbnail(data: data, stepNumber: slot.index + 1)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: SaviaSpacing.xs) {
                                Text("\(slot.index + 1). \(slot.title)")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                if slot.optional {
                                    Text("Opcional")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }
                            }
                            Text(data == nil ? slot.hint : "Foto lista · pulsa para ver en grande")
                                .font(SaviaTypography.caption)
                                .foregroundStyle(data == nil ? SaviaColor.textMuted : SaviaColor.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(slot.title), \(slot.hint), \(data == nil ? "sin foto" : "foto capturada")")

                if data != nil {
                    HStack(spacing: 4) {
                        #if os(iOS)
                        Button {
                            openGuidedCamera(startingAt: slot.index)
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.primary)
                                .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Repetir foto \(slot.title)")
                        #endif

                        Button {
                            photoSlots.removeValue(forKey: slot.index)
                            errorMessage = nil
                        } label: {
                            Image(systemName: "trash")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.danger)
                                .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Borrar foto \(slot.title)")
                    }
                } else {
                    Image(systemName: "camera")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.primary)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    @ViewBuilder
    private func photoThumbnail(data: Data?, stepNumber: Int) -> some View {
        #if os(iOS)
        if let data, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        .strokeBorder(SaviaColor.primary, lineWidth: 2)
                }
        } else {
            placeholderThumbnail(stepNumber: stepNumber, hasSyntheticData: data != nil)
        }
        #else
        placeholderThumbnail(stepNumber: stepNumber, hasSyntheticData: data != nil)
        #endif
    }

    private func placeholderThumbnail(stepNumber: Int, hasSyntheticData: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                .fill(hasSyntheticData ? SaviaColor.primaryTint : SaviaColor.surfaceSubtle)
                .frame(width: 60, height: 60)
            if hasSyntheticData {
                Image(systemName: "checkmark.circle.fill")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.primary)
            } else {
                Text("\(stepNumber)")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.textMuted)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: - Paso 3: Diagnóstico

    @ViewBuilder
    private var diagnosisStep: some View {
        if let result = diagnosisResult {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                HStack {
                    SaviaBadge(result.severity.displayName, tone: .warn, showDot: true)
                    Spacer()
                    SaviaBadge("\(result.confidencePercent)% confianza", tone: .primary, icon: "checkmark")
                }

                Text(result.primaryHypothesis)
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.text)

                SaviaProgressBar(value: result.confidence, label: "Confianza del diagnóstico")

                if !result.ruledOutCauses.isEmpty {
                    SaviaCard(isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            Text("Causas descartadas")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            ForEach(result.ruledOutCauses, id: \.self) { cause in
                                Text("• \(cause)")
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                        }
                    }
                }

                if !result.observations.isEmpty {
                    SaviaCard(isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            Text("Qué observar")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            ForEach(result.observations, id: \.self) { item in
                                Text("• \(item)")
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.text)
                            }
                        }
                    }
                }

                SaviaCard(isCompact: true) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Plan de acción")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                        ForEach(Array(result.actionSteps.enumerated()), id: \.offset) { index, action in
                            Text("\(index + 1). \(action)")
                                .font(SaviaTypography.body)
                                .foregroundStyle(SaviaColor.text)
                        }
                    }
                }

                if let suggestedDays = result.suggestedIntervalDays {
                    SaviaCard(isSelected: applyWateringAdjustment, isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            Text("Ajuste de riego sugerido")
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Text("Propone regar cada \(suggestedDays) días.")
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)

                            HStack(spacing: SaviaSpacing.sm) {
                                SaviaButton(
                                    "Aplicar ajuste",
                                    variant: applyWateringAdjustment ? .primary : .secondary,
                                    size: .compact
                                ) {
                                    applyWateringAdjustment = true
                                }
                                SaviaButton(
                                    "Mantener mi plan actual",
                                    variant: applyWateringAdjustment ? .secondary : .primary,
                                    size: .compact
                                ) {
                                    applyWateringAdjustment = false
                                }
                            }
                        }
                    }
                }

                SaviaBanner(
                    variant: .warning,
                    title: "Diagnóstico orientativo",
                    message: "Generado por IA a partir de tus síntomas y fotos; si empeora, consulta en un vivero."
                )
            }
        }
    }

    // MARK: - Paso 4: Seguimiento

    private var followUpStep: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
            Text("¿Cuándo la revisamos?")
                .font(SaviaTypography.title)
                .foregroundStyle(SaviaColor.text)

            Text("Crearemos un aviso en Hoy para hacer una foto de control y comparar su evolución.")
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)

            HStack(spacing: SaviaSpacing.sm) {
                ForEach(DiagnosisRecord.allowedFollowUpDays, id: \.self) { days in
                    SaviaChip(
                        "\(days) días",
                        icon: "calendar",
                        isSelected: followUpDays == days
                    ) {
                        followUpDays = days
                    }
                }
            }

            SaviaBanner(
                variant: .tip,
                title: "Seguimiento en \(followUpDays) días",
                message: "Verás un recordatorio directo en la pantalla Hoy para revisar \(store.displayName(forPlantID: plant.id))."
            )
        }
    }

    // MARK: - Barra inferior

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: SaviaSpacing.sm) {
                if step > 1 && step < 4 {
                    SaviaButton("Atrás", variant: .ghost, size: .compact) {
                        step -= 1
                        errorMessage = nil
                    }
                }
                if step == 1 {
                    SaviaButton(
                        "Continuar a fotos",
                        icon: "camera",
                        fullWidth: true
                    ) {
                        step = 2
                        errorMessage = nil
                    }
                    .disabled(selectedSymptoms.isEmpty)
                } else if step == 2 {
                    SaviaButton(
                        isAnalyzing ? "Analizando..." : "Analizar (\(photoSlots.count)/3)",
                        icon: "sparkles",
                        fullWidth: true
                    ) {
                        Task { await runAnalysis() }
                    }
                    .disabled(photoSlots.isEmpty || isAnalyzing)
                } else if step == 3 {
                    SaviaButton("Programar seguimiento", icon: "calendar", fullWidth: true) {
                        step = 4
                    }
                } else {
                    SaviaButton("Guardar seguimiento", icon: "checkmark", fullWidth: true) {
                        Task { await saveAndClose() }
                    }
                }
            }
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.vertical, SaviaSpacing.sm)
        }
        .background(SaviaColor.bg)
    }

    private func assignPhoto(_ data: Data) {
        if let nextEmpty = slotDefinitions.first(where: { photoSlots[$0.index] == nil })?.index {
            photoSlots[nextEmpty] = data
        } else {
            photoSlots[0] = data
        }
        errorMessage = nil
    }

    private func makeSampleJPEG(tag: UInt8) -> Data {
        Data([0xFF, 0xD8, 0xFF, 0xE1, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, tag, 0xFF, 0xD9])
    }

    private func runAnalysis() async {
        isAnalyzing = true
        defer { isAnalyzing = false }
        errorMessage = nil
        do {
            let orderedPhotos = photoSlots.keys.sorted().compactMap { photoSlots[$0] }
            let (result, sanitizedFirst) = try await store.diagnose(
                plant: plant,
                symptoms: Array(selectedSymptoms),
                note: note,
                rawPhotos: orderedPhotos
            )
            diagnosisResult = result
            initialSanitizedPhoto = sanitizedFirst
            followUpDays = result.suggestedFollowUpDays
            applyWateringAdjustment = (result.suggestedIntervalDays != nil)
            step = 3
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func saveAndClose() async {
        guard let result = diagnosisResult else { return }
        do {
            try await store.saveDiagnosis(
                plantID: plant.id,
                symptoms: Array(selectedSymptoms),
                note: note.isEmpty ? nil : note,
                initialPhotoData: initialSanitizedPhoto,
                result: result,
                applyWateringAdjustment: applyWateringAdjustment,
                followUpDays: followUpDays
            )
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}

#if os(iOS)
private struct DoctorPhotoLightboxSheet: View {
    let title: String
    let hint: String
    let photoData: Data
    let onRetake: () -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: SaviaSpacing.lg) {
                if let uiImage = UIImage(data: photoData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    SaviaEmptyState(
                        icon: "photo",
                        title: "Vista previa no disponible",
                        message: "Esta foto está lista para analizarse."
                    )
                }

                Text(hint)
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(SaviaColor.textMuted)
                    .multilineTextAlignment(.center)

                HStack(spacing: SaviaSpacing.md) {
                    SaviaButton("Repetir foto", variant: .secondary, icon: "arrow.clockwise", fullWidth: true) {
                        onRetake()
                    }
                    SaviaButton("Borrar", variant: .destructive, icon: "trash", fullWidth: true) {
                        onDelete()
                    }
                }
            }
            .padding(SaviaSpacing.lg)
            .background(SaviaColor.bg)
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}
#endif
