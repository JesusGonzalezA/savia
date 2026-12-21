import DesignSystem
import Domain
import SwiftUI
#if os(iOS)
import PhotosUI
#endif

struct AddPlantSheet: View {
    let store: GardenStore
    let defaultRoomID: UUID?

    @Environment(\.dismiss) private var dismiss

    @State private var identificationResult: IdentificationResult?
    @State private var selectedSpecies: Species?
    @State private var isManualMode = false
    @State private var manualSpeciesText = ""
    @State private var nickname = ""
    @State private var selectedRoomID: UUID?
    @State private var lightExposure: PlantLightExposure = .nearWindow
    @State private var lightCalibration: LightCalibration = .auto
    @State private var climateExposure: ClimateExposure = .away
    @State private var plantSize: PlantSize = .medium
    @State private var hasDrainageSaucer = false
    @State private var photoData: Data?
    @State private var isIdentifying = false
    @State private var errorMessage: String?

    #if os(iOS)
    @State private var pickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var cameraNotice: String?
    #endif

    public init(
        store: GardenStore,
        defaultRoomID: UUID?,
        prefilledSpecies: Species? = nil,
        prefilledPhotoData: Data? = nil
    ) {
        self.store = store
        self.defaultRoomID = defaultRoomID
        let initialRoomID = defaultRoomID ?? store.rooms.first?.id
        _selectedRoomID = State(initialValue: initialRoomID)
        _selectedSpecies = State(initialValue: prefilledSpecies)
        _photoData = State(initialValue: prefilledPhotoData)
        let initialPlacement = initialRoomID.flatMap { store.room(for: $0)?.placement } ?? .indoor
        _lightExposure = State(initialValue: PlantLightExposure.defaultValue(for: initialPlacement))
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

                    photoSection
                    speciesSection
                    nicknameSection
                    roomSection
                    if let selectedRoom {
                        exposureAndClimateSection(for: selectedRoom)
                    }

                }
                .padding(SaviaSpacing.lg)
            }
            .scrollDismissesKeyboard(.interactively)

            VStack(spacing: 0) {
                Divider()
                SaviaButton(
                    "Guardar planta",
                    icon: "checkmark",
                    fullWidth: true
                ) {
                    Task { await savePlant() }
                }
                .disabled(isIdentifying)
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.vertical, SaviaSpacing.sm)
            }
            .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle("Añadir planta")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
            }
            #if os(iOS)
            .onChange(of: pickerItem) { _, newItem in
                guard let newItem else { return }
                Task { await loadPickedPhoto(newItem) }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPickerView { capturedJPEG in
                    Task { await runIdentification(rawData: capturedJPEG) }
                }
                .ignoresSafeArea()
            }
            #endif
        }
    }

    private var photoSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Identificar por foto")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            if let photoData {
                PlantScannerPreview(photoData: photoData, isScanning: isIdentifying)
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
                "Hacer foto con la cámara",
                icon: "camera.fill",
                fullWidth: true
            ) {
                openCamera()
            }
            .disabled(isIdentifying)

            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                HStack(spacing: SaviaSpacing.sm) {
                    Image(systemName: "photo.on.rectangle")
                        .accessibilityHidden(true)
                    Text("Elegir foto de mi galería")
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
            .disabled(isIdentifying)
            #endif

            if store.isUITestMode {
                SaviaButton(
                    isIdentifying ? "Identificando..." : "Identificar con foto de muestra",
                    variant: .secondary,
                    icon: "camera.fill",
                    fullWidth: true
                ) {
                    Task { await identifyWithSamplePhoto() }
                }
                .disabled(isIdentifying)
            }

            if let result = identificationResult {
                identificationResultsView(result)
            }
        }
    }

    private func identificationResultsView(_ result: IdentificationResult) -> some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            HStack {
                Text("¿Es una de estas?")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)
                Spacer()
                SaviaBadge(result.providerName, tone: .neutral)
            }

            if result.isLowConfidence {
                SaviaBanner(
                    variant: .warning,
                    title: "Confianza baja",
                    message: "No estamos seguros. Revisa las opciones o escribe la especie"
                )
            }

            ForEach(Array(result.candidates.enumerated()), id: \.offset) { _, candidate in
                let isSelected = selectedSpecies?.scientificName == candidate.species.scientificName
                let commonLabel = candidate.species.commonName ?? candidate.species.scientificName
                Button {
                    selectedSpecies = candidate.species
                    isManualMode = false
                    errorMessage = nil
                } label: {
                    SaviaCard(isSelected: isSelected, isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                            HStack {
                                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                    Text(candidate.species.scientificName)
                                        .font(SaviaTypography.bodyStrong.italic())
                                        .foregroundStyle(SaviaColor.text)
                                    if let common = candidate.species.commonName {
                                        Text(common)
                                            .font(SaviaTypography.subhead)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }
                                }
                                Spacer()
                                Text("\(candidate.confidencePercent)%")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                            }
                            SaviaProgressBar(
                                value: candidate.confidence,
                                label: "Confianza"
                            )
                        }
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(candidate.species.scientificName), \(commonLabel), \(candidate.confidencePercent) por ciento de confianza")
                    .accessibilityAddTraits(isSelected ? [.isSelected] : [])
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var speciesSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            HStack {
                Text("Especie")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                Spacer()
                Button(isManualMode ? "Ocultar manual" : "Escribir especie a mano") {
                    isManualMode.toggle()
                    if isManualMode {
                        selectedSpecies = nil
                    }
                }
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.primary)
            }

            if let selectedSpecies, !isManualMode {
                SaviaCard(isSelected: true, isCompact: true) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        Text(selectedSpecies.scientificName)
                            .font(SaviaTypography.bodyStrong.italic())
                            .foregroundStyle(SaviaColor.text)
                        if let common = selectedSpecies.commonName {
                            Text(common)
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                    }
                }
            }

            if isManualMode {
                TextField("Ej. Romero o Monstera deliciosa", text: $manualSpeciesText)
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
                    .accessibilityLabel("Nombre de la especie")

                let suggestions = LocalPlantCatalog.searchSpecies(manualSpeciesText, limit: 8)
                if !suggestions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: SaviaSpacing.xs) {
                            ForEach(suggestions, id: \.scientificName) { suggestion in
                                let label = suggestion.commonName.map { "\(suggestion.scientificName) (\($0))" } ?? suggestion.scientificName
                                SaviaChip(label, isSelected: selectedSpecies == suggestion) {
                                    selectedSpecies = suggestion
                                    manualSpeciesText = suggestion.commonName ?? suggestion.scientificName
                                    errorMessage = nil
                                }
                            }
                        }
                    }
                }

                if !manualSpeciesText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isKnownManualSpecies {
                    SaviaBanner(
                        variant: .info,
                        title: "Especie fuera del catálogo local",
                        message: "Si tienes configurada tu clave de Gemini, prepararemos su ficha y la guardaremos en este iPhone."
                    )
                }
            }
        }
    }

    private var nicknameSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("Apodo (opcional)")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
            TextField("Por ejemplo, Monsti", text: $nickname)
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
                .accessibilityLabel("Apodo de la planta")
        }
    }

    private var roomSection: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text("¿En qué estancia está?")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: SaviaSpacing.xs) {
                    ForEach(store.rooms) { room in
                        SaviaChip(
                            room.name,
                            icon: room.placement == .outdoor ? "sun.max" : "house",
                            isSelected: selectedRoomID == room.id
                        ) {
                            selectedRoomID = room.id
                            if (room.placement == .outdoor) != lightExposure.isOutdoor {
                                lightExposure = PlantLightExposure.defaultValue(for: room.placement)
                            }
                            if !ClimateExposure.availableOptions(for: room).contains(climateExposure) {
                                climateExposure = .away
                            }
                        }
                        .accessibilityLabel("Estancia: \(room.name)")
                    }
                }
            }
        }
    }

    private var selectedRoom: Room? {
        selectedRoomID.flatMap { store.room(for: $0) }
    }

    private func exposureAndClimateSection(for room: Room) -> some View {
        let exposureOptions = PlantLightExposure.options(for: room.placement)
        let climateOptions = ClimateExposure.availableOptions(for: room)
        let previewLight = store.effectiveLightPreview(
            room: room,
            exposure: lightExposure,
            calibration: lightCalibration
        )

        return VStack(alignment: .leading, spacing: SaviaSpacing.md) {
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
                            .accessibilityLabel("Posición: \(option.displayName)")
                        }
                    }
                }

                Text("Ajuste fino de luz (cortinas, reflejos)")
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.textMuted)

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
                            .accessibilityLabel("Calibración de luz: \(option.displayName)")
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
                            SaviaChip(
                                "\(size.displayName)",
                                icon: "leaf",
                                isSelected: plantSize == size
                            ) {
                                plantSize = size
                            }
                            .accessibilityLabel("Tamaño: \(size.displayName), \(size.subtitle)")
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
                                        icon: climateIcon(for: option),
                                        isSelected: climateExposure.isSelectedOption(option)
                                    ) {
                                        climateExposure = climateExposure.toggling(option)
                                    }
                                    .accessibilityLabel("Climatización: \(option.displayName)")
                                }
                            }
                        }
                    }
                }
        }
    }

    private func climateIcon(for option: ClimateExposure) -> String {
        switch option {
        case .nearHeating: "flame"
        case .underAC: "snowflake"
        case .nearHeatingAndAC, .underHeatPump: "wind"
        case .away: "leaf"
        }
    }

    private var isKnownManualSpecies: Bool {
        LocalPlantCatalog.entry(for: manualSpeciesText) != nil
    }

    private func identifyWithSamplePhoto() async {
        // JPEG mínimo válido con segmento APP1 simulado que `JPEGMetadataStripper` limpiará.
        let sampleJPEG = Data([0xFF, 0xD8, 0xFF, 0xE1, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        await runIdentification(rawData: sampleJPEG)
    }

    #if os(iOS)
    private func openCamera() {
        cameraNotice = nil
        switch CameraAvailability.status() {
        case .available:
            showingCamera = true
        case .denied:
            cameraNotice = "Activa el permiso de cámara para Savia en los Ajustes del iPhone o elige una foto de tu galería."
        case .unavailable:
            cameraNotice = "Este dispositivo no tiene cámara disponible. Elige una foto de tu galería."
        }
    }

    private func loadPickedPhoto(_ item: PhotosPickerItem) async {
        if let data = try? await item.loadTransferable(type: Data.self) {
            let normalized = await Task.detached(priority: .userInitiated) {
                PhotoNormalizer.normalizeToJPEG(data)
            }.value
            await runIdentification(rawData: normalized)
        }
        pickerItem = nil
    }
    #endif

    private func runIdentification(rawData: Data) async {
        photoData = rawData
        isIdentifying = true
        defer { isIdentifying = false }
        errorMessage = nil
        identificationResult = nil
        do {
            let normalized = await Task.detached(priority: .userInitiated) {
                PhotoNormalizer.normalizeToJPEG(rawData)
            }.value
            photoData = normalized
            let result = try await store.identifyPlant(rawJPEGData: normalized)
            identificationResult = result
            if !result.isLowConfidence {
                selectedSpecies = result.candidates.first?.species
            }
        } catch {
            identificationResult = nil
            errorMessage = GardenStore.userMessage(for: error)
        }
    }

    private func savePlant() async {
        errorMessage = nil
        guard let selectedRoomID else {
            errorMessage = GardenStore.userMessage(for: PlantValidationError.roomRequired)
            return
        }

        let resolvedSpecies: Species?
        if let selectedSpecies {
            resolvedSpecies = selectedSpecies
        } else if isManualMode {
            let cleaned = manualSpeciesText.trimmingCharacters(in: .whitespacesAndNewlines)
            if cleaned.isEmpty {
                resolvedSpecies = nil
            } else {
                resolvedSpecies = try? Species(scientificName: cleaned, commonName: cleaned)
            }
        } else {
            resolvedSpecies = nil
        }

        guard let resolvedSpecies else {
            errorMessage = GardenStore.userMessage(for: PlantValidationError.emptySpecies)
            return
        }

        do {
            try await store.addPlant(
                species: resolvedSpecies,
                nickname: nickname,
                roomID: selectedRoomID,
                photoData: photoData,
                lightExposure: lightExposure,
                lightCalibration: lightCalibration,
                climateExposure: climateExposure,
                size: plantSize,
                hasDrainageSaucer: hasDrainageSaucer
            )
            dismiss()
        } catch {
            errorMessage = GardenStore.userMessage(for: error)
        }
    }
}
