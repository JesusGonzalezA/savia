import DesignSystem
import Domain
import SwiftUI

public enum TodayDisplayMode: String, CaseIterable, Sendable {
    case today = "Hoy"
    case calendar = "Calendario"
}

public struct TodayTabView: View {
    @Bindable private var store: GardenStore
    private let isActive: Bool
    @State private var displayMode: TodayDisplayMode = .today
    @State private var showingCreateHouse = false
    @State private var reviewTarget: DiagnosisRecord?
    @State private var doctorPlantTarget: Plant?
    @State private var moistureCheckTarget: WateringTask?
    @State private var showingBulkMoistureCheck = false
    @State private var expandedAdviceGroupIDs: Set<String> = []
    @State private var waterCelebrationTrigger = 0
    @State private var isCelebratingWater = false

    public init(store: GardenStore, isActive: Bool = true) {
        self.store = store
        self.isActive = isActive
    }

    private var isHeroActive: Bool {
        isActive
            && !showingCreateHouse
            && reviewTarget == nil
            && doctorPlantTarget == nil
            && moistureCheckTarget == nil
            && !showingBulkMoistureCheck
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let house = store.house {
                        let seasonTheme = mapSeason(store.currentAtmosphere().season)
                        weatherCard(house: house)
                            .zIndex(1)

                        SaviaSoilGround(
                            waterPulseTrigger: waterCelebrationTrigger,
                            seasonTheme: seasonTheme
                        ) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                                modeSelector
                                if displayMode == .today {
                                    followUpsSection
                                    wateringSections
                                    careRecommendationsSection
                                    adviceSection
                                } else {
                                    WateringCalendarView(store: store, usesSoilBackground: true)
                                }
                            }
                            .padding(.horizontal, SaviaSpacing.lg)
                            .padding(.top, 64)
                            .padding(.bottom, SaviaSpacing.xl)
                            .frame(maxWidth: .infinity, minHeight: 540, alignment: .topLeading)
                        }
                        .padding(.top, -56)
                    } else if store.hasLoadedInitialData {
                        welcomeOnboarding
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity, minHeight: 540)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(SaviaColor.soilBase.ignoresSafeArea())
            .ignoresSafeArea(edges: .top)
            #if os(iOS)
            .toolbar(.hidden, for: .navigationBar)
            #endif
            .sheet(isPresented: $showingCreateHouse) {
                HouseFormSheet(store: store, existingHouse: nil)
            }
            .sheet(item: $reviewTarget) { record in
                FollowUpReviewSheet(store: store, record: record) {
                    doctorPlantTarget = store.plant(for: record.plantID)
                }
            }
            .sheet(item: $doctorPlantTarget) { plant in
                DoctorFlowSheet(store: store, plant: plant)
            }
            .sheet(item: $moistureCheckTarget) { task in
                SubstrateCheckSheet(store: store, task: task)
            }
            .sheet(isPresented: $showingBulkMoistureCheck) {
                BulkSubstrateCheckSheet(
                    store: store,
                    plantCount: store.todayPlan.dueToday.count
                ) {
                    triggerWaterCelebration()
                }
            }
        }
    }

    // MARK: - Direct House Onboarding

    private var welcomeOnboarding: some View {
        let atmosphere = store.currentAtmosphere()
        let seasonTheme: SaviaSeasonTheme = mapSeason(atmosphere.season)
        let period: SaviaSkyPeriod = mapPeriod(atmosphere.timeOfDay)

        return VStack(alignment: .leading, spacing: 0) {
            SaviaSkyHero(
                zoneLabel: "Savia",
                greeting: "Tu jardín empieza aquí",
                period: period,
                periodLabel: atmosphere.timeOfDay.displayName,
                periodIcon: atmosphere.timeOfDay.icon,
                seasonTheme: seasonTheme,
                seasonLabel: atmosphere.seasonDisplayName,
                seasonIcon: atmosphere.seasonIcon,
                moonLabel: atmosphere.moon.phase.displayName,
                moonSymbol: atmosphere.moon.phase.sfSymbol,
                moonIlluminationPercent: atmosphere.moon.illuminationPercent,
                moonTip: atmosphere.moon.phase.gardeningTip,
                temperatureCelsius: 19,
                minTemperatureCelsius: 11,
                maxTemperatureCelsius: 23,
                humidityPercent: nil,
                rainMillimeters: 0,
                mascotMood: .happy,
                isActive: isHeroActive
            )
            .zIndex(1)

            SaviaSoilGround(seasonTheme: seasonTheme) {
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        Text("Tu jardín empieza aquí")
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.onSoil)
                        Text("Registra tu casa para calcular el riego y el ambiente según tu clima local.")
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.onSoilMuted)
                    }

                    SaviaCard {
                        VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                            HStack(spacing: SaviaSpacing.sm) {
                                Image(systemName: "lock.shield.fill")
                                    .font(SaviaTypography.title)
                                    .foregroundStyle(SaviaColor.primary)
                                    .accessibilityHidden(true)
                                Text("Privacidad primero")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                            }
                            Text("Solo guardamos tu zona aproximada (~1 km), nunca tu dirección exacta.")
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)

                            SaviaButton("Crear mi casa", icon: "house.fill", fullWidth: true) {
                                showingCreateHouse = true
                            }
                        }
                    }

                    Spacer(minLength: SaviaSpacing.xxxl)
                }
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.top, 64)
                .padding(.bottom, SaviaSpacing.xl)
                .frame(maxWidth: .infinity, minHeight: 540, alignment: .topLeading)
            }
            .padding(.top, -56)
        }
    }

    // MARK: - Mode Selector

    private var modeSelector: some View {
        HStack(spacing: SaviaSpacing.sm) {
            SaviaChip(
                "Hoy",
                icon: "drop",
                isSelected: displayMode == .today
            ) {
                displayMode = .today
            }
            .accessibilityLabel("Vista Hoy")

            SaviaChip(
                "Calendario",
                icon: "calendar",
                isSelected: displayMode == .calendar
            ) {
                displayMode = .calendar
            }
            .accessibilityLabel("Vista Calendario")
        }
    }

    // MARK: - Follow Ups

    @ViewBuilder
    private var followUpsSection: some View {
        if !store.dueFollowUps.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Seguimientos pendientes")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.onSoil)

                ForEach(store.dueFollowUps) { record in
                    let name = store.displayName(forPlantID: record.plantID)
                    SaviaCard(isCompact: true) {
                        HStack(spacing: SaviaSpacing.md) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text(name)
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text("Revisión de evolución pendiente")
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            SaviaButton("Revisar", size: .compact, icon: "camera") {
                                reviewTarget = record
                            }
                            .accessibilityLabel("Revisar seguimiento de \(name)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Illustrated Kyoto Hero

    @ViewBuilder
    private func weatherCard(house: House) -> some View {
        let weather = store.weather ?? DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.5
        )
        let atmosphere = store.currentAtmosphere()
        let mood: SaviaSproutMascot.Mood = {
            if isCelebratingWater { return .celebrating }
            if atmosphere.timeOfDay == .night { return .sleepy }
            if !store.todayPlan.dueToday.isEmpty { return .thirsty }
            return .happy
        }()

        SaviaSkyHero(
            zoneLabel: house.location.zoneLabel,
            greeting: atmosphere.timeOfDay.greeting,
            period: mapPeriod(atmosphere.timeOfDay),
            periodLabel: atmosphere.timeOfDay.displayName,
            periodIcon: atmosphere.timeOfDay.icon,
            seasonTheme: mapSeason(atmosphere.season),
            seasonLabel: atmosphere.seasonDisplayName,
            seasonIcon: atmosphere.seasonIcon,
            moonLabel: atmosphere.moon.phase.displayName,
            moonSymbol: atmosphere.moon.phase.sfSymbol,
            moonIlluminationPercent: atmosphere.moon.illuminationPercent,
            moonTip: atmosphere.moon.phase.gardeningTip,
            temperatureCelsius: Int(weather.temperatureCelsius.rounded()),
            minTemperatureCelsius: Int(weather.minTemperatureCelsius.rounded()),
            maxTemperatureCelsius: Int(weather.maxTemperatureCelsius.rounded()),
            humidityPercent: weather.relativeHumidityPercent.map { Int($0.rounded()) },
            rainMillimeters: weather.expectedRainMillimetersTomorrow,
            mascotMood: mood,
            celebrationTrigger: waterCelebrationTrigger,
            isActive: isHeroActive
        )
    }

    // MARK: - Watering Sections

    @ViewBuilder
    private var wateringSections: some View {
        let plan = store.todayPlan
        if store.plants.isEmpty {
            SaviaEmptyState(
                icon: "leaf",
                title: "Aún no tienes plantas",
                message: "Añade tu primera planta en Jardín o desde el Escáner para ver cuándo y cuánto regarla.",
                mood: .happy,
                useLeafIllustration: true
            )
        } else if plan.dueToday.isEmpty && plan.postponedByRain.isEmpty {
            SaviaEmptyState(
                icon: "checkmark.circle",
                title: "Hoy no toca regar ninguna planta",
                message: upcomingMessage(for: plan.nextUpcomingDate),
                mood: .celebrating,
                useLeafIllustration: true
            )
        } else {
            if !plan.dueToday.isEmpty {
                VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                        Text("Regar hoy · \(plan.dueToday.count)")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.onSoil)
                            .shadow(color: .black.opacity(0.45), radius: 3, x: 0, y: 1)

                        if plan.dueToday.count > 1 {
                            HStack(spacing: SaviaSpacing.sm) {
                                SaviaLeafActionButton(
                                    "Regar todas",
                                    icon: "drop.fill",
                                    isSecondary: false,
                                    showLeafAccent: true
                                ) {
                                    Task {
                                        try? await store.markAllDueTodayWatered()
                                        triggerWaterCelebration()
                                    }
                                }
                                .accessibilityLabel("Marcar todos los riegos de hoy como hechos")

                                SaviaLeafActionButton(
                                    "Revisar todas",
                                    icon: "humidity",
                                    isSecondary: true,
                                    showLeafAccent: false
                                ) {
                                    showingBulkMoistureCheck = true
                                }
                                .accessibilityLabel("Revisar sustrato de todas las plantas de hoy")
                            }
                        }
                    }

                    ForEach(plan.dueToday) { task in
                        wateringRow(task: task, postponed: false)
                    }
                }
            }

            if !plan.postponedByRain.isEmpty {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    Text("Puedes saltártelo")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.onSoil)

                    ForEach(plan.postponedByRain) { task in
                        wateringRow(task: task, postponed: true)
                    }
                }
            }
        }
    }

    private func wateringRow(task: WateringTask, postponed: Bool) -> some View {
        SaviaCard(isCompact: true) {
            HStack(alignment: .center, spacing: SaviaSpacing.sm) {
                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    NavigationLink {
                        PlantDetailView(store: store, plantID: task.plantID)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.plantDisplayName)
                                .font(SaviaTypography.bodyStrong)
                                .foregroundStyle(SaviaColor.text)
                            Text(postponed ? "\(task.roomName) · \(task.postponeReason ?? "Previsión de lluvia")" : task.roomName)
                                .font(SaviaTypography.subhead)
                                .foregroundStyle(SaviaColor.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if !postponed {
                        HStack(spacing: SaviaSpacing.xs) {
                            SaviaBadge("\(task.amountMilliliters) ml", tone: .water, icon: "drop.fill")

                            Button {
                                moistureCheckTarget = task
                            } label: {
                                Text("¿Húmeda?")
                                    .font(SaviaTypography.caption)
                                    .foregroundStyle(SaviaColor.water)
                                    .padding(.horizontal, SaviaSpacing.sm)
                                    .padding(.vertical, 5)
                                    .background(SaviaColor.waterTint, in: Capsule())
                                    .overlay {
                                        Capsule()
                                            .strokeBorder(SaviaColor.water.opacity(0.45), lineWidth: 1)
                                    }
                                    .frame(minHeight: SaviaTouchTarget.minSize)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Comprobar sustrato de \(task.plantDisplayName)")
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                SaviaLeafActionButton(
                    "Regada",
                    icon: "checkmark",
                    isSecondary: postponed,
                    showLeafAccent: !postponed
                ) {
                    Task {
                        try? await store.markWatered(plantID: task.plantID)
                        triggerWaterCelebration()
                    }
                }
                .accessibilityLabel(
                    postponed
                        ? "Regar \(task.plantDisplayName) igualmente"
                        : "Marcar \(task.plantDisplayName) como regada"
                )
            }
        }
    }

    // MARK: - Care & Advice

    @ViewBuilder
    private var careRecommendationsSection: some View {
        if !store.careRecommendations.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                HStack {
                    Text("Abono y prevención")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.onSoil)
                    Spacer()
                    if store.careRecommendations.count > 1 {
                        SaviaButton("Hechas todas", variant: .secondary, size: .compact, icon: "checkmark") {
                            Task { try? await store.markAllCareRecommendationsDone() }
                        }
                        .accessibilityLabel("Marcar todos los cuidados de hoy como hechos")
                    }
                }

                ForEach(store.careRecommendations) { rec in
                    SaviaCard(isCompact: true) {
                        HStack(spacing: SaviaSpacing.md) {
                            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                Text("\(rec.plantDisplayName) · \(rec.kind.displayName)")
                                    .font(SaviaTypography.bodyStrong)
                                    .foregroundStyle(SaviaColor.text)
                                Text(rec.detailMessage)
                                    .font(SaviaTypography.subhead)
                                    .foregroundStyle(SaviaColor.textMuted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            SaviaButton("Hecho", variant: .secondary, size: .compact, icon: "checkmark") {
                                Task {
                                    switch rec.kind {
                                    case .fertilize:
                                        try? await store.markFertilized(plantID: rec.plantID)
                                    case .pestPrevention:
                                        try? await store.markPreventiveTreatmentDone(plantID: rec.plantID)
                                    }
                                }
                            }
                            .accessibilityLabel("Marcar \(rec.kind.displayName.lowercased()) hecho para \(rec.plantDisplayName)")
                        }
                    }
                }
            }
        }
    }

    private struct AdviceGroup: Identifiable {
        let id: String
        let kind: EnvironmentAdviceKind
        let roomID: UUID
        let items: [EnvironmentAdvice]

        var suggestedRoomID: UUID? {
            items.compactMap(\.suggestedRoomID).first
        }

        var suggestedRoomName: String? {
            items.compactMap(\.suggestedRoomName).first
        }

        var temperatureCelsius: Double? {
            items.compactMap(\.temperatureCelsius).first
        }
    }

    private var groupedAdvice: [AdviceGroup] {
        let combined = store.environmentAdvice + store.relocationAdvice
        var order: [String] = []
        var buckets: [String: [EnvironmentAdvice]] = [:]

        for item in combined {
            let key = "\(item.kind.rawValue)-\(item.roomID.uuidString)"
            guard !store.isAdviceGroupDismissed(key: key) else { continue }
            if buckets[key] == nil {
                order.append(key)
            }
            buckets[key, default: []].append(item)
        }

        return order.compactMap { key in
            guard let items = buckets[key], let first = items.first else { return nil }
            return AdviceGroup(id: key, kind: first.kind, roomID: first.roomID, items: items)
        }
    }

    @ViewBuilder
    private var adviceSection: some View {
        let groups = groupedAdvice
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                HStack {
                    Text("Consejos")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(SaviaColor.onSoil)
                    Spacer()
                    Text("Desliza para marcar hecho")
                        .font(SaviaTypography.caption)
                        .foregroundStyle(SaviaColor.onSoilMuted)
                }

                ForEach(groups) { group in
                    SwipeableAdviceCard(onComplete: {
                        withAnimation(.easeOut(duration: 0.2)) {
                            store.dismissAdviceGroup(key: group.id)
                        }
                    }) {
                        adviceCardContent(for: group)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func adviceCardContent(for group: AdviceGroup) -> some View {
        let isMultiple = group.items.count > 1
        let isExpanded = expandedAdviceGroupIDs.contains(group.id)
        let roomName = store.room(for: group.roomID)?.name ?? "la estancia"
        let plantNames: [String] = group.items.compactMap { item in
            item.plantID.map { store.displayName(forPlantID: $0) }
        }

        let title: String = isMultiple
            ? "\(adviceTitle(for: group.kind)) · \(group.items.count) plantas"
            : adviceTitle(for: group.kind)

        let message: String = {
            if !isMultiple, let item = group.items.first {
                if let suggested = item.suggestedRoomName {
                    return "\(item.message) Sugerencia: mover a \(suggested)."
                }
                return item.message
            }
            let joinedNames = formattedList(plantNames)
            let tempPrefix: String = {
                if group.kind == .frostWarning, let t = group.temperatureCelsius {
                    return "Mínima de \(Int(t.rounded())) °C · "
                }
                return ""
            }()
            let suggestionSuffix = group.suggestedRoomName.map { " Sugerencia: mover a \($0)." } ?? ""
            return "\(tempPrefix)\(joinedNames) en \(roomName).\(suggestionSuffix)"
        }()

        VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
            ZStack(alignment: .topTrailing) {
                SaviaBanner(
                    variant: bannerVariant(for: group.kind),
                    title: title,
                    message: message,
                    icon: adviceIcon(for: group.kind)
                )

                if isMultiple {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if isExpanded {
                                expandedAdviceGroupIDs.remove(group.id)
                            } else {
                                expandedAdviceGroupIDs.insert(group.id)
                            }
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(SaviaTypography.caption.weight(.bold))
                            .foregroundStyle(SaviaColor.textMuted)
                            .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isExpanded ? "Colapsar \(title)" : "Ver plantas de \(title)")
                }
            }

            if isMultiple && isExpanded {
                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    ForEach(Array(group.items.enumerated()), id: \.offset) { _, item in
                        if let plantID = item.plantID {
                            let name = store.displayName(forPlantID: plantID)
                            HStack(spacing: SaviaSpacing.sm) {
                                Text("• \(name)")
                                    .font(SaviaTypography.subhead.weight(.semibold))
                                    .foregroundStyle(SaviaColor.onSoil)
                                Spacer()
                                if let destID = item.suggestedRoomID, let destName = item.suggestedRoomName {
                                    SaviaButton("Mover a \(destName)", variant: .secondary, size: .compact, icon: "arrow.right") {
                                        Task { try? await store.movePlant(id: plantID, toRoom: destID) }
                                    }
                                    .accessibilityLabel("Mover \(name) a \(destName)")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, SaviaSpacing.sm)
                .padding(.vertical, SaviaSpacing.xs)
            }

            // Botones de acción rápida según el tipo de consejo
            HStack(spacing: SaviaSpacing.sm) {
                if group.kind == .ventilateRoom {
                    SaviaButton("Hecho", variant: .secondary, size: .compact, icon: "checkmark") {
                        withAnimation(.easeOut(duration: 0.2)) {
                            store.dismissAdviceGroup(key: group.id)
                        }
                    }
                    .accessibilityLabel("Marcar ventilación de \(roomName) como hecha")
                }

                if group.kind == .deployAwning || group.kind == .retractAwning {
                    SaviaButton(
                        group.kind == .deployAwning ? "Marcar toldo bajado" : "Marcar toldo recogido",
                        variant: .secondary,
                        size: .compact,
                        icon: "sun.haze"
                    ) {
                        Task { try? await store.toggleAwning(roomID: group.roomID) }
                    }
                }

                if let destID = group.suggestedRoomID, let destName = group.suggestedRoomName {
                    let movableIDs = group.items.compactMap(\.plantID)
                    if !movableIDs.isEmpty {
                        let buttonLabel = movableIDs.count > 1 ? "Mover todas a \(destName)" : "Mover a \(destName)"
                        SaviaButton(buttonLabel, variant: .secondary, size: .compact, icon: "arrow.right") {
                            Task { try? await store.movePlants(ids: movableIDs, toRoom: destID) }
                        }
                        .accessibilityLabel(buttonLabel)
                    }
                }
            }
        }
    }

    private func formattedList(_ names: [String]) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]) y \(names[1])"
        default:
            let head = names.dropLast().joined(separator: ", ")
            return "\(head) y \(names.last ?? "")"
        }
    }

    // MARK: - Helpers

    private func triggerWaterCelebration() {
        waterCelebrationTrigger += 1
        isCelebratingWater = true
        let currentTrigger = waterCelebrationTrigger
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1500))
            if waterCelebrationTrigger == currentTrigger {
                isCelebratingWater = false
            }
        }
    }

    private func mapPeriod(_ timeOfDay: TimeOfDay) -> SaviaSkyPeriod {
        switch timeOfDay {
        case .dawn: .dawn
        case .morning: .morning
        case .afternoon: .afternoon
        case .dusk: .dusk
        case .night: .night
        }
    }

    private func mapSeason(_ season: Season) -> SaviaSeasonTheme {
        switch season {
        case .spring: .spring
        case .summer: .summer
        case .autumn: .autumn
        case .winter: .winter
        }
    }

    private func upcomingMessage(for date: Date?) -> String {
        guard let date else {
            return "Todo al día por ahora."
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return "Próximo riego previsto: \(formatter.string(from: date))."
    }

    private func bannerVariant(for kind: EnvironmentAdviceKind) -> SaviaBanner.Variant {
        switch kind {
        case .frostWarning, .heatwaveWarning, .nearActiveHeating, .underActiveAC, .deployAwning: .warning
        case .ventilateRoom, .retractAwning: .tip
        default: .info
        }
    }

    private func adviceTitle(for kind: EnvironmentAdviceKind) -> String {
        switch kind {
        case .ventilateRoom: "Ventilación"
        case .nearActiveHeating: "Junto a calefacción activa"
        case .underActiveAC: "Bajo aire acondicionado activo"
        case .deployAwning: "Bajar el toldo"
        case .retractAwning: "Recoger el toldo"
        case .frostWarning: "Aviso de helada"
        case .heatwaveWarning: "Ola de calor"
        case .relocationTooDark: "Poca luz"
        case .relocationDirectSunBurn: "Demasiado sol directo"
        case .relocationMoveIndoors: "Planta de interior"
        }
    }

    private func adviceIcon(for kind: EnvironmentAdviceKind) -> String {
        switch kind {
        case .ventilateRoom: "wind"
        case .nearActiveHeating: "flame"
        case .underActiveAC, .frostWarning: "snowflake"
        case .deployAwning, .retractAwning: "sun.haze.fill"
        case .heatwaveWarning: "thermometer.sun.fill"
        default: "sun.max"
        }
    }
}

private struct SubstrateCheckSheet: View {
    let store: GardenStore
    let task: WateringTask
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                Text("¿Cómo notas el sustrato de \(task.plantDisplayName)?")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.text)

                Text("Mete el dedo unos 2–3 cm en la tierra. Así evitamos regar cuando todavía hay humedad.")
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(SaviaColor.textMuted)

                ForEach(SubstrateMoistureCheck.allCases, id: \.self) { option in
                    Button {
                        Task {
                            try? await store.deferWateringForMoisture(plantID: task.plantID, moisture: option)
                            dismiss()
                        }
                    } label: {
                        SaviaCard(isCompact: true) {
                            HStack(spacing: SaviaSpacing.md) {
                                Image(systemName: option == .dry ? "sun.max" : (option == .slightlyMoist ? "humidity" : "drop.fill"))
                                    .font(SaviaTypography.title)
                                    .foregroundStyle(option == .dry ? SaviaColor.warn : SaviaColor.water)
                                    .accessibilityHidden(true)

                                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                    Text(option.displayName)
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Text(option.detail)
                                        .font(SaviaTypography.subhead)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .contentShape(Rectangle())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(option.displayName). \(option.detail)")
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(SaviaSpacing.lg)
            .background(SaviaColor.bg)
            .navigationTitle("Comprobar sustrato")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

private struct BulkSubstrateCheckSheet: View {
    let store: GardenStore
    let plantCount: Int
    let onWateredAll: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                Text("¿Cómo está el sustrato de las \(plantCount) plantas?")
                    .font(SaviaTypography.title)
                    .foregroundStyle(SaviaColor.text)

                Text("Aplica la revisión a todas las plantas pendientes de hoy y guarda el resultado en su histórico de aprendizaje.")
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(SaviaColor.textMuted)

                ForEach(SubstrateMoistureCheck.allCases, id: \.self) { option in
                    Button {
                        Task {
                            try? await store.deferAllDueTodayForMoisture(option)
                            if option == .dry {
                                onWateredAll()
                            }
                            dismiss()
                        }
                    } label: {
                        SaviaCard(isCompact: true) {
                            HStack(spacing: SaviaSpacing.md) {
                                Image(systemName: option == .dry ? "sun.max" : (option == .slightlyMoist ? "humidity" : "drop.fill"))
                                    .font(SaviaTypography.title)
                                    .foregroundStyle(option == .dry ? SaviaColor.warn : SaviaColor.water)
                                    .accessibilityHidden(true)

                                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                    Text(option == .dry ? "Secas · regar todas" : option.displayName)
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)
                                    Text(option.detail)
                                        .font(SaviaTypography.subhead)
                                        .foregroundStyle(SaviaColor.textMuted)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .contentShape(Rectangle())
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Todas: \(option.displayName). \(option.detail)")
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(SaviaSpacing.lg)
            .background(SaviaColor.bg)
            .navigationTitle("Revisar todas")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

/// Contenedor con gesto horizontal suave para marcar un consejo como hecho deslizando la tarjeta.
private struct SwipeableAdviceCard<Content: View>: View {
    let onComplete: () -> Void
    @ViewBuilder let content: Content

    @State private var dragOffset: CGFloat = 0
    private let dismissThreshold: CGFloat = 84

    var body: some View {
        ZStack {
            if abs(dragOffset) > 6 {
                HStack {
                    if dragOffset < 0 { Spacer() }
                    Label("Hecho", systemImage: "checkmark.circle.fill")
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(SaviaColor.onPrimary)
                        .padding(.horizontal, SaviaSpacing.lg)
                    if dragOffset > 0 { Spacer() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    SaviaColor.primary,
                    in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                )
            }

            content
                .offset(x: dragOffset)
                .highPriorityGesture(
                    DragGesture(minimumDistance: 16, coordinateSpace: .local)
                        .onChanged { value in
                            guard abs(value.translation.width) > abs(value.translation.height) else { return }
                            dragOffset = value.translation.width
                        }
                        .onEnded { value in
                            if abs(value.translation.width) >= dismissThreshold {
                                #if os(iOS)
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                #endif
                                onComplete()
                            }
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                dragOffset = 0
                            }
                        }
                )
        }
        .accessibilityAction(named: "Marcar consejo como hecho") {
            onComplete()
        }
    }
}
