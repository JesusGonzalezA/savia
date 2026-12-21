import DesignSystem
import Domain
import SwiftUI
#if os(iOS)
import PhotosUI
#endif

private enum ScannerMode: String, CaseIterable {
    case pokedex = "Pokédex"
    case wishlist = "Deseos"
}

private enum HabitatFilter: String, CaseIterable, Identifiable {
    case all = "Todas"
    case indoor = "Interior"
    case outdoor = "Exterior"
    case both = "Interior o exterior"
    case owned = "En casa"

    var id: String { rawValue }
}

/// Pestaña "Escáner": Pokédex botánica con escaneo de cámara, compatibilidad por estancia y lista de deseos (@REQ-053).
public struct ScannerTabView: View {
    @Bindable private var store: GardenStore

    @State private var mode: ScannerMode = .pokedex
    @State private var searchQuery = ""
    @State private var habitatFilter: HabitatFilter = .all

    @State private var scannedPhotoData: Data?
    @State private var identificationResult: IdentificationResult?
    @State private var isIdentifying = false
    @State private var scanError: String?
    @State private var adoptTarget: AdoptTarget?

    #if os(iOS)
    @State private var pickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var cameraNotice: String?
    #endif

    public init(store: GardenStore) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                modeSelector
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                    .background(SaviaColor.bg)

                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        if mode == .pokedex {
                            scannerCard
                            pokedexBrowser
                        } else {
                            wishlistSection
                        }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.top, SaviaSpacing.sm)
                    .padding(.bottom, SaviaSpacing.xl)
                }
            }
            .background(SaviaColor.bg)
            .navigationTitle("Escáner")
            .sheet(item: $adoptTarget) { target in
                AddPlantSheet(
                    store: store,
                    defaultRoomID: target.bestRoomID,
                    prefilledSpecies: target.species,
                    prefilledPhotoData: target.photoData
                )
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

    // MARK: - Mode Switcher

    private var modeSelector: some View {
        HStack(spacing: SaviaSpacing.sm) {
            SaviaChip(
                "Pokédex",
                icon: "book.closed.fill",
                isSelected: mode == .pokedex
            ) {
                mode = .pokedex
            }
            .accessibilityIdentifier("scanner_mode_pokedex")
            .accessibilityLabel("Modo Pokédex")

            let wishlistTitle = store.wishlist.isEmpty ? "Deseos" : "Deseos · \(store.wishlist.count)"
            SaviaChip(
                wishlistTitle,
                icon: "heart.fill",
                isSelected: mode == .wishlist
            ) {
                mode = .wishlist
            }
            .accessibilityIdentifier("scanner_mode_wishlist")
            .accessibilityLabel("Lista de deseos")

            Spacer()
        }
    }

    // MARK: - Scanner Card (Herbolario Mode)

    private var scannerCard: some View {
        SaviaCard {
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                HStack(spacing: SaviaSpacing.sm) {
                    Image(systemName: "camera.viewfinder")
                        .font(SaviaTypography.title)
                        .foregroundStyle(SaviaColor.primary)
                        .accessibilityHidden(true)
                    Text("Modo herbolario")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.text)
                }

                Text("Escanea cualquier planta en un vivero o herbolario para ver sus cuidados, si es de interior o exterior y en qué estancia de tu casa encaja.")
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(SaviaColor.textMuted)

                if let scannedPhotoData {
                    PlantScannerPreview(photoData: scannedPhotoData, isScanning: isIdentifying)
                }

                if let scanError {
                    SaviaBanner(
                        variant: .warning,
                        title: "No se pudo identificar",
                        message: scanError
                    )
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
                    "Escanear con cámara",
                    icon: "camera.viewfinder",
                    fullWidth: true
                ) {
                    openCamera()
                }
                .disabled(isIdentifying)

                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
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
                .disabled(isIdentifying)
                #endif

                if store.isUITestMode {
                    SaviaButton(
                        isIdentifying ? "Escaneando..." : "Escanear foto de muestra",
                        variant: .secondary,
                        icon: "viewfinder",
                        fullWidth: true
                    ) {
                        Task { await identifyWithSamplePhoto() }
                    }
                    .disabled(isIdentifying)
                }

                if let result = identificationResult {
                    identificationResults(result)
                }
            }
        }
    }

    private func identificationResults(_ result: IdentificationResult) -> some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Divider()
            HStack {
                Text("Resultados del escaneo")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                Spacer()
                SaviaBadge(result.providerName, tone: .neutral)
            }

            if result.isLowConfidence {
                SaviaBanner(
                    variant: .warning,
                    title: "Confianza baja",
                    message: "Prueba con una foto más clara de la hoja o búscala en la Pokédex."
                )
            }

            ForEach(Array(result.candidates.enumerated()), id: \.offset) { _, candidate in
                let habitat = store.speciesHabitat(for: candidate.species.scientificName)
                let commonLabel = candidate.species.commonName ?? candidate.species.scientificName
                NavigationLink {
                    SpeciesPokedexDetailView(
                        store: store,
                        species: candidate.species,
                        scannedPhotoData: scannedPhotoData
                    )
                } label: {
                    SaviaCard(isCompact: true, isSubtle: true) {
                        HStack(spacing: SaviaSpacing.md) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text(commonLabel)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text("\(candidate.species.scientificName) · \(habitat.displayName) · \(candidate.confidencePercent)%")
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Image(systemName: "chevron.right")
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.textMuted)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(candidate.species.scientificName), \(commonLabel), \(habitat.displayName), \(candidate.confidencePercent) por ciento de confianza")
            }
        }
    }

    // MARK: - Pokédex Browser

    private var pokedexBrowser: some View {
        let entries = filteredEntries
        return VStack(alignment: .leading, spacing: SaviaSpacing.md) {
            Text("Pokédex botánica · \(entries.count)")
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            searchBar

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: SaviaSpacing.xs) {
                    ForEach(HabitatFilter.allCases) { filter in
                        SaviaChip(
                            filter.rawValue,
                            icon: habitatFilterIcon(filter),
                            isSelected: habitatFilter == filter
                        ) {
                            habitatFilter = filter
                        }
                    }
                }
            }

            if entries.isEmpty {
                SaviaEmptyState(
                    icon: "magnifyingglass",
                    title: "Sin coincidencias",
                    message: "Prueba con otro nombre común, científico o filtro de hábitat."
                )
            } else {
                ForEach(entries, id: \.species.scientificName) { entry in
                    let isOwned = store.ownsSpecies(scientificName: entry.species.scientificName)
                    let isWished = store.isInWishlist(scientificName: entry.species.scientificName)
                    let habitat = entry.environmentNeeds.habitat
                    NavigationLink {
                        SpeciesPokedexDetailView(
                            store: store,
                            species: entry.species,
                            scannedPhotoData: nil
                        )
                    } label: {
                        SaviaCard(isCompact: true) {
                            HStack(spacing: SaviaSpacing.md) {
                                Image(systemName: habitat.iconName)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.primary)
                                    .frame(width: 40, height: 40)
                                    .background(
                                        SaviaColor.primaryTint,
                                        in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                    )
                                    .accessibilityHidden(true)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.species.commonName ?? entry.species.scientificName)
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Text(entry.species.scientificName)
                                        .font(SaviaTypography.caption.italic())
                                        .foregroundStyle(SaviaColor.textMuted)
                                    Text("\(habitat.displayName) · \(entry.careGuide.lightSummary)")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)

                                HStack(spacing: SaviaSpacing.xs) {
                                    if isOwned {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(SaviaColor.primary)
                                            .accessibilityLabel("En tu casa")
                                    }
                                    if isWished {
                                        Image(systemName: "heart.fill")
                                            .foregroundStyle(SaviaColor.accent)
                                            .accessibilityLabel("En tu lista de deseos")
                                    }
                                    Image(systemName: "chevron.right")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: SaviaSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(SaviaColor.textMuted)
                .accessibilityHidden(true)

            TextField("Buscar especie en la Pokédex", text: $searchQuery)
                .font(SaviaTypography.body)
                .autocorrectionDisabled()
                .accessibilityLabel("Buscar especie en la Pokédex")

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

    private var filteredEntries: [PlantCatalogEntry] {
        let query = searchQuery
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)

        return LocalPlantCatalog.allEntries.filter { entry in
            let matchesHabitat: Bool = {
                switch habitatFilter {
                case .all: true
                case .indoor: entry.environmentNeeds.habitat == .indoor
                case .outdoor: entry.environmentNeeds.habitat == .outdoor
                case .both: entry.environmentNeeds.habitat == .indoorOrOutdoor
                case .owned: store.ownsSpecies(scientificName: entry.species.scientificName)
                }
            }()
            guard matchesHabitat else { return false }
            guard !query.isEmpty else { return true }

            let fields = [
                entry.species.scientificName,
                entry.species.commonName ?? "",
            ] + entry.aliases

            return fields.contains {
                $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
                    .contains(query)
            }
        }
    }

    private func habitatFilterIcon(_ filter: HabitatFilter) -> String {
        switch filter {
        case .all: "square.grid.2x2"
        case .indoor: "house.fill"
        case .outdoor: "sun.max.fill"
        case .both: "sun.horizon.fill"
        case .owned: "checkmark.circle.fill"
        }
    }

    // MARK: - Wishlist Section

    @ViewBuilder
    private var wishlistSection: some View {
        if store.wishlist.isEmpty {
            SaviaEmptyState(
                icon: "heart",
                title: "Tu lista de deseos está vacía",
                message: "Escanea una planta o explora la Pokédex para guardar tus favoritas y ver dónde encajan en tu casa."
            )
        } else {
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                Text("Mis deseos · \(store.wishlist.count)")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)

                ForEach(store.wishlist) { item in
                    let habitat = store.speciesHabitat(for: item.species.scientificName)
                    let fits = store.roomFits(for: item.species.scientificName)
                    let bestFit = fits.first
                    let displayName = item.species.commonName ?? item.species.scientificName

                    SaviaCard(isCompact: true) {
                        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                            NavigationLink {
                                SpeciesPokedexDetailView(
                                    store: store,
                                    species: item.species,
                                    scannedPhotoData: item.photoData
                                )
                            } label: {
                                HStack(spacing: SaviaSpacing.md) {
                                    PlantThumbnail(photoData: item.photoData, size: 56)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(displayName)
                                            .font(SaviaTypography.bodyStrong)
                                            .foregroundStyle(SaviaColor.text)
                                        Text("\(item.species.scientificName) · \(habitat.displayName)")
                                            .font(SaviaTypography.caption)
                                            .foregroundStyle(SaviaColor.textMuted)
                                        if let bestFit {
                                            let prefix = bestFit.level == .notRecommended ? "Revisar:" : "Mejor sitio:"
                                            Text("\(prefix) \(bestFit.room.name) · \(bestFit.level.displayName)")
                                                .font(SaviaTypography.caption)
                                                .foregroundStyle(bestFitColor(bestFit.level))
                                        } else {
                                            Text("Añade estancias en Jardín para ver compatibilidad")
                                                .font(SaviaTypography.caption)
                                                .foregroundStyle(SaviaColor.textMuted)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Image(systemName: "chevron.right")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                        .accessibilityHidden(true)
                                }
                            }
                            .buttonStyle(.plain)

                            HStack(spacing: SaviaSpacing.sm) {
                                if !store.rooms.isEmpty {
                                    SaviaButton("Añadir a mi casa", size: .compact, icon: "plus") {
                                        adoptTarget = AdoptTarget(
                                            species: item.species,
                                            photoData: item.photoData,
                                            bestRoomID: bestFit?.room.id
                                        )
                                    }
                                }
                                SaviaButton("Quitar", variant: .destructive, size: .compact, icon: "trash") {
                                    Task { await store.removeFromWishlist(id: item.id) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Identification Actions

    #if os(iOS)
    private func openCamera() {
        cameraNotice = nil
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showingCamera = true
        } else {
            cameraNotice = "Este dispositivo no tiene cámara disponible. Puedes elegir una foto de tu galería o explorar la Pokédex."
        }
    }

    private func loadPickedPhoto(_ item: PhotosPickerItem) async {
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else { return }
            await runIdentification(rawData: data)
        } catch {
            scanError = "No se pudo leer la foto seleccionada."
        }
    }
    #endif

    private func identifyWithSamplePhoto() async {
        // JPEG mínimo válido con segmento APP1 simulado que `JPEGMetadataStripper` limpiará.
        let minimalJPEG = Data([0xFF, 0xD8, 0xFF, 0xE1, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        await runIdentification(rawData: minimalJPEG)
    }

    private func runIdentification(rawData: Data) async {
        isIdentifying = true
        defer { isIdentifying = false }
        scanError = nil
        scannedPhotoData = rawData
        do {
            let result = try await store.identifyPlant(rawJPEGData: rawData)
            identificationResult = result
        } catch {
            identificationResult = nil
            scanError = GardenStore.userMessage(for: error)
        }
    }

    private func bestFitColor(_ level: RoomFitLevel) -> Color {
        switch level {
        case .ideal: SaviaColor.primary
        case .acceptable: SaviaColor.warn
        case .notRecommended: SaviaColor.danger
        }
    }
}

private struct AdoptTarget: Identifiable {
    let id = UUID()
    let species: Species
    let photoData: Data?
    let bestRoomID: UUID?
}

// MARK: - Pokédex Detail View

public struct SpeciesPokedexDetailView: View {
    @Bindable private var store: GardenStore
    private let species: Species
    private let scannedPhotoData: Data?

    @State private var careGuide: CareGuide?
    @State private var careError: String?
    @State private var isLoadingCare = false
    @State private var showingAddSheet = false

    public init(store: GardenStore, species: Species, scannedPhotoData: Data?) {
        self.store = store
        self.species = species
        self.scannedPhotoData = scannedPhotoData
    }

    private var displayName: String {
        species.commonName ?? species.scientificName
    }

    public var body: some View {
        let needs = SpeciesEnvironmentNeeds.forSpecies(species.scientificName)
        let profile = WateringProfile.forSpecies(species.scientificName)
        let fits = store.roomFits(for: species.scientificName)
        let bestRoomID = fits.first?.room.id
        let isWished = store.isInWishlist(scientificName: species.scientificName)
        let isOwned = store.ownsSpecies(scientificName: species.scientificName)

        ScrollView {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                // Cabecera botánica tipo dossier Pokédex
                SaviaCard {
                    VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                        HStack(alignment: .center, spacing: SaviaSpacing.md) {
                            PlantThumbnail(photoData: scannedPhotoData, size: 76)

                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text(displayName)
                                    .font(SaviaTypography.title)
                                    .foregroundStyle(SaviaColor.text)
                                Text(species.scientificName)
                                    .font(SaviaTypography.subhead.italic())
                                    .foregroundStyle(SaviaColor.textMuted)
                                HStack(spacing: SaviaSpacing.xs) {
                                    Image(systemName: needs.habitat.iconName)
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.primary)
                                        .accessibilityHidden(true)
                                    Text(needs.habitat.displayName)
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.primary)
                                    if isOwned {
                                        Text("· En casa")
                                            .font(SaviaTypography.caption)
                                            .foregroundStyle(SaviaColor.primary)
                                    }
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Divider()

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: SaviaSpacing.md),
                                GridItem(.flexible(), spacing: SaviaSpacing.md),
                            ],
                            alignment: .leading,
                            spacing: SaviaSpacing.md
                        ) {
                            specCell(
                                icon: needs.habitat.iconName,
                                tint: SaviaColor.primary,
                                background: SaviaColor.primaryTint,
                                label: "Hábitat",
                                value: needs.habitat.displayName
                            )
                            specCell(
                                icon: "snowflake",
                                tint: needs.coldSensitive ? SaviaColor.warn : SaviaColor.primary,
                                background: needs.coldSensitive ? SaviaColor.warnTint : SaviaColor.primaryTint,
                                label: "Frío",
                                value: needs.coldSensitive ? "Sensible al frío" : "Resiste heladas"
                            )
                            specCell(
                                icon: "sun.max.fill",
                                tint: SaviaColor.primary,
                                background: SaviaColor.primaryTint,
                                label: "Luz ideal",
                                value: needs.minimumLight.displayName
                            )
                            specCell(
                                icon: "drop.fill",
                                tint: SaviaColor.water,
                                background: SaviaColor.waterTint,
                                label: "Riego base",
                                value: "\(profile.baseAmountMilliliters) ml · cada \(profile.baseIntervalDays) d"
                            )
                        }
                    }
                }

                // Compatibilidad con las estancias de tu casa
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    Text("¿Dónde ponerla en tu casa?")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.text)

                    if fits.isEmpty {
                        SaviaBanner(
                            variant: .info,
                            title: "Aún no tienes estancias",
                            message: "Crea tu casa y tus estancias en Jardín → Casa para ver exactamente dónde encaja esta especie."
                        )
                    } else {
                        ForEach(fits) { fit in
                            SaviaCard(isCompact: true) {
                                HStack(alignment: .top, spacing: SaviaSpacing.md) {
                                    Image(systemName: fitIcon(fit.level))
                                        .font(SaviaTypography.title)
                                        .foregroundStyle(fitColor(fit.level))
                                        .accessibilityHidden(true)

                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack {
                                            Text(fit.room.name)
                                                .font(SaviaTypography.bodyStrong)
                                                .foregroundStyle(SaviaColor.text)
                                            Spacer()
                                            Text(fit.level.displayName)
                                                .font(SaviaTypography.caption)
                                                .foregroundStyle(fitColor(fit.level))
                                        }
                                        Text(fit.reason)
                                            .font(SaviaTypography.subhead)
                                            .foregroundStyle(SaviaColor.textMuted)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(fit.room.name): \(fit.level.displayName). \(fit.reason)")
                        }
                    }
                }

                // Cuidados
                VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                    Text("Cuidados")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.text)

                    if isLoadingCare {
                        ProgressView("Preparando ficha de cuidados...")
                            .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
                    } else if let careGuide {
                        VStack(spacing: SaviaSpacing.sm) {
                            HStack(alignment: .top, spacing: SaviaSpacing.sm) {
                                infoCard(title: "Luz", icon: "sun.max", value: careGuide.lightSummary)
                                infoCard(title: "Riego", icon: "drop", value: careGuide.wateringSummary)
                            }
                            .fixedSize(horizontal: false, vertical: true)

                            HStack(alignment: .top, spacing: SaviaSpacing.sm) {
                                infoCard(title: "Humedad", icon: "humidity", value: careGuide.humiditySummary)
                                infoCard(title: "Temperatura", icon: "thermometer.medium", value: careGuide.temperatureSummary)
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
                        SaviaBanner(variant: .warning, title: "Ficha no disponible", message: careError)
                    }
                }

                // Acciones
                VStack(spacing: SaviaSpacing.sm) {
                    SaviaButton(
                        isWished ? "Quitar de deseos" : "Guardar en deseos",
                        variant: isWished ? .secondary : .primary,
                        icon: isWished ? "heart.slash.fill" : "heart.fill",
                        fullWidth: true
                    ) {
                        Task {
                            try? await store.toggleWishlist(
                                species: species,
                                photoData: scannedPhotoData
                            )
                        }
                    }

                    if !store.rooms.isEmpty {
                        SaviaButton(
                            "Añadir a mi casa",
                            variant: .secondary,
                            icon: "plus",
                            fullWidth: true
                        ) {
                            showingAddSheet = true
                        }
                    }
                }
            }
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.top, SaviaSpacing.lg)
            .padding(.bottom, SaviaSpacing.xl)
        }
        .background(SaviaColor.bg)
        .navigationTitle(displayName)
        .task(id: species.scientificName) {
            await loadCareGuide()
        }
        .sheet(isPresented: $showingAddSheet) {
            AddPlantSheet(
                store: store,
                defaultRoomID: bestRoomID,
                prefilledSpecies: species,
                prefilledPhotoData: scannedPhotoData
            )
        }
    }

    private func specCell(icon: String, tint: Color, background: Color, label: String, value: String) -> some View {
        HStack(alignment: .center, spacing: SaviaSpacing.sm) {
            Image(systemName: icon)
                .font(SaviaTypography.subhead.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(background, in: RoundedRectangle(cornerRadius: SaviaRadius.xs, style: .continuous))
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

    private func infoCard(title: String, icon: String, value: String) -> some View {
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

    private func fitIcon(_ level: RoomFitLevel) -> String {
        switch level {
        case .ideal: "checkmark.circle.fill"
        case .acceptable: "exclamationmark.circle.fill"
        case .notRecommended: "xmark.circle.fill"
        }
    }

    private func fitColor(_ level: RoomFitLevel) -> Color {
        switch level {
        case .ideal: SaviaColor.primary
        case .acceptable: SaviaColor.warn
        case .notRecommended: SaviaColor.danger
        }
    }

    private func loadCareGuide() async {
        isLoadingCare = true
        defer { isLoadingCare = false }
        careError = nil
        do {
            careGuide = try await store.careGuide(for: species.scientificName)
        } catch {
            careGuide = nil
            careError = GardenStore.userMessage(for: error)
        }
    }
}
