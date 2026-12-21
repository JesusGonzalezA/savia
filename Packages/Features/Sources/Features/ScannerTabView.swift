import DesignSystem
import Domain
import SwiftUI
#if os(iOS)
import PhotosUI
#endif

private enum ScannerMode: String, CaseIterable {
    case pokedex = "Catálogo"
    case wishlist = "Deseos"
}

private enum HabitatFilter: String, CaseIterable, Identifiable {
    case all = "Todas"
    case owned = "En casa"
    case indoor = "Interior"
    case outdoor = "Exterior"
    case both = "Interior o exterior"

    var id: String { rawValue }
}

/// Pestaña "Escáner": Pokédex botánica de 100 especies en cuadrícula 2 columnas (#001–#100)
/// con láminas ensombrecidas hasta descubrirlas, botón flotante ergonómico de escaneo en la zona del pulgar,
/// compatibilidad con las estancias de tu casa y lista de deseos (@REQ-053).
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
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    cleanHeader

                    modeSelector
                        .padding(.horizontal, SaviaSpacing.lg)
                        .padding(.bottom, SaviaSpacing.sm)

                    ScrollView {
                        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                            if mode == .pokedex {
                                activeScanFeedbackSection
                                pokedexGridSection
                            } else {
                                wishlistSection
                            }
                        }
                        .padding(.horizontal, SaviaSpacing.lg)
                        .padding(.top, SaviaSpacing.xs)
                        .padding(.bottom, 92)
                    }
                }
                .background(SaviaColor.bg.ignoresSafeArea())

                floatingScanButton
                    .padding(.trailing, SaviaSpacing.lg)
                    .padding(.bottom, SaviaSpacing.md)
            }
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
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

    // MARK: - Clean Editorial Header

    private var cleanHeader: some View {
        let totalCount = LocalPlantCatalog.allEntries.count
        let discoveredCount = store.discoveredCatalogCount()
        let ratio = totalCount > 0 ? Double(discoveredCount) / Double(totalCount) : 0

        return VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            HStack(alignment: .bottom, spacing: SaviaSpacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Escáner")
                        .font(SaviaTypography.display)
                        .foregroundStyle(SaviaColor.text)

                    Text("\(discoveredCount) de \(totalCount) especies descubiertas")
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(SaviaTypography.caption)
                        .foregroundStyle(SaviaColor.primary)
                        .accessibilityHidden(true)
                    Text("\(discoveredCount)/\(totalCount)")
                        .font(SaviaTypography.caption)
                        .foregroundStyle(SaviaColor.primary)
                }
                .padding(.horizontal, SaviaSpacing.sm)
                .padding(.vertical, 6)
                .background(SaviaColor.primaryTint, in: Capsule())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(SaviaColor.surfaceSubtle)
                    Capsule()
                        .fill(SaviaColor.primary)
                        .frame(width: max(8, geo.size.width * ratio))
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
        }
        .padding(.horizontal, SaviaSpacing.lg)
        .padding(.top, SaviaSpacing.md)
        .padding(.bottom, SaviaSpacing.sm)
    }

    // MARK: - Pure Mode Selector (Catálogo / Deseos)

    private var modeSelector: some View {
        HStack(spacing: SaviaSpacing.sm) {
            SaviaChip(
                "Catálogo",
                icon: "square.grid.2x2.fill",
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

    // MARK: - Floating Thumb-Zone Scan Pill

    @ViewBuilder
    private var floatingScanButton: some View {
        HStack(spacing: SaviaSpacing.sm) {
            if store.isUITestMode {
                Button {
                    Task { await identifyWithSamplePhoto() }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "viewfinder")
                            .font(SaviaTypography.bodyStrong)
                        Text(isIdentifying ? "Escaneando..." : "Escanear foto de muestra")
                            .font(SaviaTypography.bodyStrong)
                    }
                    .foregroundStyle(SaviaColor.onPrimary)
                    .padding(.horizontal, SaviaSpacing.lg)
                    .frame(height: 52)
                    .background(
                        ZStack {
                            Capsule()
                                .fill(SaviaColor.primaryDepth)
                                .offset(y: 3.5)
                            Capsule()
                                .fill(SaviaColor.primary)
                        }
                    )
                    .shadow(color: Color.black.opacity(0.22), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
                .disabled(isIdentifying)
                .accessibilityLabel("Escanear foto de muestra")
            } else {
                #if os(iOS)
                Button {
                    openCamera()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "camera.viewfinder")
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                        Text("Escanear")
                            .font(SaviaTypography.bodyStrong)
                    }
                    .foregroundStyle(SaviaColor.onPrimary)
                    .padding(.horizontal, SaviaSpacing.lg)
                    .frame(height: 52)
                    .background(
                        ZStack {
                            Capsule()
                                .fill(SaviaColor.primaryDepth)
                                .offset(y: 3.5)
                            Capsule()
                                .fill(SaviaColor.primary)
                        }
                    )
                    .shadow(color: Color.black.opacity(0.22), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
                .disabled(isIdentifying)
                .accessibilityLabel("Escanear planta con cámara")
                #endif
            }
        }
    }

    // MARK: - Active Scan Results

    @ViewBuilder
    private var activeScanFeedbackSection: some View {
        #if os(iOS)
        if let cameraNotice {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                SaviaBanner(
                    variant: .warning,
                    title: "Cámara no disponible",
                    message: cameraNotice,
                    icon: "camera.badge.ellipsis"
                )
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: SaviaSpacing.sm) {
                        Image(systemName: "photo.on.rectangle")
                            .accessibilityHidden(true)
                        Text("Elegir foto de galería")
                            .font(SaviaTypography.bodyStrong)
                    }
                    .foregroundStyle(SaviaColor.primary)
                    .padding(.horizontal, SaviaSpacing.md)
                    .frame(minHeight: SaviaTouchTarget.minSize)
                    .background(SaviaColor.primaryTint, in: Capsule())
                }
            }
        }
        #endif

        if let scanError {
            SaviaBanner(
                variant: .warning,
                title: "No se pudo identificar",
                message: scanError
            )
        }

        if scannedPhotoData != nil || identificationResult != nil {
            SaviaCard {
                VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                    HStack {
                        Text(isIdentifying ? "Analizando la planta..." : "¡Especie detectada!")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)
                        Spacer()
                        if !isIdentifying {
                            Button("Cerrar") {
                                scannedPhotoData = nil
                                identificationResult = nil
                            }
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.primary)
                        }
                    }

                    if let scannedPhotoData, isIdentifying {
                        PlantScannerPreview(photoData: scannedPhotoData, isScanning: true)
                    }

                    if let result = identificationResult {
                        if result.isLowConfidence {
                            SaviaBanner(
                                variant: .warning,
                                title: "Confianza baja",
                                message: "Acércate un poco más a una hoja bien iluminada o búscala abajo en el catálogo."
                            )
                        }

                        ForEach(Array(result.candidates.enumerated()), id: \.offset) { _, candidate in
                            let habitat = store.speciesHabitat(for: candidate.species.scientificName)
                            let commonLabel = candidate.species.commonName ?? candidate.species.scientificName
                            NavigationLink {
                                SpeciesPokedexDetailView(
                                    store: store,
                                    species: candidate.species,
                                    scannedPhotoData: scannedPhotoData,
                                    unlockOnAppear: true
                                )
                            } label: {
                                SaviaCard(isCompact: true, isSubtle: true) {
                                    HStack(spacing: SaviaSpacing.md) {
                                        SaviaBotanicalSpecimenArt(
                                            scientificName: candidate.species.scientificName,
                                            photoData: scannedPhotoData,
                                            size: 52,
                                            isDiscovered: true
                                        )

                                        VStack(alignment: .leading, spacing: 2) {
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
                                .contentShape(Rectangle())
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("\(candidate.species.scientificName), \(commonLabel), \(habitat.displayName), \(candidate.confidencePercent) por ciento de confianza")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2-Column Collectible Pokédex Grid

    private var pokedexGridSection: some View {
        let entries = filteredEntries
        let columns = [
            GridItem(.flexible(), spacing: SaviaSpacing.sm),
            GridItem(.flexible(), spacing: SaviaSpacing.sm),
        ]

        return VStack(alignment: .leading, spacing: SaviaSpacing.md) {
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
                LazyVGrid(columns: columns, spacing: SaviaSpacing.sm) {
                    ForEach(entries, id: \.species.scientificName) { entry in
                        pokedexPlateCard(entry: entry)
                    }
                }
            }
        }
    }

    private func pokedexPlateCard(entry: PlantCatalogEntry) -> some View {
        let scientific = entry.species.scientificName
        let common = entry.species.commonName ?? scientific
        let number = LocalPlantCatalog.pokedexNumber(for: scientific) ?? 0
        let numberText = String(format: "#%03d", number)
        let isOwned = store.ownsSpecies(scientificName: scientific)
        let isWished = store.isInWishlist(scientificName: scientific)
        let isDiscovered = store.isSpeciesDiscovered(scientific)
        let habitat = entry.environmentNeeds.habitat
        let customPhoto = store.plants.first(where: { $0.species.scientificName.caseInsensitiveCompare(scientific) == .orderedSame })?.photoData
            ?? store.wishlistItem(forScientificName: scientific)?.photoData

        return NavigationLink {
            SpeciesPokedexDetailView(
                store: store,
                species: entry.species,
                scannedPhotoData: customPhoto,
                unlockOnAppear: false
            )
        } label: {
            SaviaCard(isCompact: true, isSubtle: !isDiscovered) {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    HStack {
                        Text(numberText)
                            .font(.system(.caption2, design: .monospaced, weight: .bold))
                            .foregroundStyle(SaviaColor.textMuted)
                        Spacer()
                        plateStatusSeal(isOwned: isOwned, isWished: isWished, isDiscovered: isDiscovered)
                    }

                    HStack {
                        Spacer()
                        SaviaBotanicalSpecimenArt(
                            scientificName: scientific,
                            photoData: customPhoto,
                            size: 74,
                            isDiscovered: isDiscovered
                        )
                        Spacer()
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(common)
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(isDiscovered ? SaviaColor.text : SaviaColor.textMuted)
                            .lineLimit(1)

                        HStack(spacing: 4) {
                            Image(systemName: habitat.iconName)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(isDiscovered ? SaviaColor.primary : SaviaColor.textMuted)
                                .accessibilityHidden(true)
                            Text(habitat == .indoorOrOutdoor ? "Mixto" : habitat.displayName)
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.textMuted)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(numberText) \(common), \(scientific), \(habitat.displayName), \(isDiscovered ? "descubierta" : "por descubrir")")
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func plateStatusSeal(isOwned: Bool, isWished: Bool, isDiscovered: Bool) -> some View {
        if isOwned {
            HStack(spacing: 3) {
                Image(systemName: "checkmark.circle.fill")
                Text("Casa")
            }
            .font(SaviaTypography.micro)
            .foregroundStyle(SaviaColor.primary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(SaviaColor.primaryTint, in: Capsule())
        } else if isWished {
            HStack(spacing: 3) {
                Image(systemName: "heart.fill")
                Text("Deseo")
            }
            .font(SaviaTypography.micro)
            .foregroundStyle(SaviaColor.danger)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(SaviaColor.dangerTint, in: Capsule())
        } else if isDiscovered {
            HStack(spacing: 3) {
                Image(systemName: "sparkles")
                Text("Vista")
            }
            .font(SaviaTypography.micro)
            .foregroundStyle(SaviaColor.water)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(SaviaColor.waterTint, in: Capsule())
        } else {
            Text("Sombra")
                .font(SaviaTypography.micro)
                .foregroundStyle(SaviaColor.textMuted)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(SaviaColor.bg, in: Capsule())
        }
    }

    private var searchBar: some View {
        HStack(spacing: SaviaSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(SaviaColor.textMuted)
                .accessibilityHidden(true)

            TextField("Buscar entre \(LocalPlantCatalog.allEntries.count) especies...", text: $searchQuery)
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
        .background(SaviaColor.surface, in: Capsule())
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
                message: "Escanea plantas en un vivero o explora las láminas del catálogo para guardar tus favoritas."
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
                                    scannedPhotoData: item.photoData,
                                    unlockOnAppear: false
                                )
                            } label: {
                                HStack(spacing: SaviaSpacing.md) {
                                    SaviaBotanicalSpecimenArt(
                                        scientificName: item.species.scientificName,
                                        photoData: item.photoData,
                                        size: 60,
                                        isDiscovered: true
                                    )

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
                                    SaviaButton("Añadir a mis plantas", size: .compact, icon: "plus") {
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
            cameraNotice = "Este dispositivo no tiene cámara disponible. Puedes elegir una foto de tu galería o explorar el catálogo."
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
        let minimalJPEG = Data([0xFF, 0xD8, 0xFF, 0xE1, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xDA, 0x00, 0x02, 0xFF, 0xD9])
        await runIdentification(rawData: minimalJPEG)
    }

    private func runIdentification(rawData: Data) async {
        mode = .pokedex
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

// MARK: - Collectible Botanical Card Detail View

public struct SpeciesPokedexDetailView: View {
    @Bindable private var store: GardenStore
    private let species: Species
    private let scannedPhotoData: Data?
    private let unlockOnAppear: Bool

    @State private var careGuide: CareGuide?
    @State private var careError: String?
    @State private var isLoadingCare = false
    @State private var showingAddSheet = false

    public init(
        store: GardenStore,
        species: Species,
        scannedPhotoData: Data?,
        unlockOnAppear: Bool = false
    ) {
        self.store = store
        self.species = species
        self.scannedPhotoData = scannedPhotoData
        self.unlockOnAppear = unlockOnAppear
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
        let isDiscovered = store.isSpeciesDiscovered(species.scientificName)
        let number = LocalPlantCatalog.pokedexNumber(for: species.scientificName)
        let numberLabel = number.map { String(format: "#%03d · LÁMINA BOTÁNICA", $0) } ?? "ESPECIE ESCANEADA"

        ScrollView {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                SaviaCard {
                    VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                        HStack(alignment: .center, spacing: SaviaSpacing.md) {
                            SaviaBotanicalSpecimenArt(
                                scientificName: species.scientificName,
                                photoData: scannedPhotoData,
                                size: 80,
                                isDiscovered: isDiscovered
                            )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(numberLabel)
                                    .font(.system(.caption2, design: .monospaced, weight: .bold))
                                    .foregroundStyle(SaviaColor.primary)

                                Text(displayName)
                                    .font(SaviaTypography.title)
                                    .foregroundStyle(SaviaColor.text)

                                Text(species.scientificName)
                                    .font(SaviaTypography.subhead.italic())
                                    .foregroundStyle(SaviaColor.textMuted)

                                HStack(spacing: 4) {
                                    Image(systemName: isDiscovered ? "sparkles" : "eye.slash")
                                        .font(SaviaTypography.caption)
                                    Text(
                                        isOwned
                                            ? "En tu jardín"
                                            : (isDiscovered ? "Descubierta en catálogo" : "Ensombrecida · escanéala o guárdala")
                                    )
                                    .font(SaviaTypography.caption)
                                }
                                .foregroundStyle(isDiscovered ? SaviaColor.primary : SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Divider()

                        HStack(spacing: SaviaSpacing.sm) {
                            visualMeterTile(title: "Hábitat") {
                                HStack(spacing: 4) {
                                    Image(systemName: needs.habitat.iconName)
                                        .foregroundStyle(SaviaColor.primary)
                                    Text(needs.habitat == .indoorOrOutdoor ? "Mixto" : needs.habitat.displayName)
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.text)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Hábitat: \(needs.habitat.displayName)")

                            visualMeterTile(title: "Sed") {
                                HStack(spacing: 3) {
                                    ForEach(0..<4, id: \.self) { idx in
                                        Image(systemName: "drop.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(SaviaColor.water.opacity(idx < profile.waterNeedDots ? 1.0 : 0.22))
                                    }
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Sed: \(profile.waterNeedDots) de 4 gotas")

                            visualMeterTile(title: "Sol") {
                                HStack(spacing: 3) {
                                    ForEach(0..<4, id: \.self) { idx in
                                        Image(systemName: "sun.max.fill")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(SaviaColor.warn.opacity(idx < needs.sunNeedDots ? 1.0 : 0.22))
                                    }
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Sol: \(needs.sunNeedDots) de 4 soles")
                        }
                    }
                }

                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    Text("¿Dónde ponerla en tu casa?")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.text)

                    if fits.isEmpty {
                        SaviaBanner(
                            variant: .info,
                            title: "Aún no tienes estancias",
                            message: "Crea tu casa y tus estancias en Jardín → Casa para ver dónde encaja esta especie."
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
                            "Añadir a mis plantas",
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
        #if os(iOS)
        .toolbar(.visible, for: .navigationBar)
        #endif
        .task(id: species.scientificName) {
            if unlockOnAppear {
                await store.markSpeciesDiscovered(species.scientificName)
            }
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

    private func visualMeterTile<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(SaviaTypography.micro)
                .foregroundStyle(SaviaColor.textMuted)
            content()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            SaviaColor.surfaceSubtle,
            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
        )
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
