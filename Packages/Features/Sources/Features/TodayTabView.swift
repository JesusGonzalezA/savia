import DesignSystem
import Domain
import SwiftUI

public enum TodayDisplayMode: String, CaseIterable, Sendable {
    case today = "Hoy"
    case calendar = "Calendario"
}

public struct TodayTabView: View {
    @Bindable private var store: GardenStore
    @State private var displayMode: TodayDisplayMode = .today
    @State private var reviewTarget: DiagnosisRecord?
    @State private var doctorPlantTarget: Plant?
    @State private var moistureCheckTarget: WateringTask?

    public init(store: GardenStore) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                    if let house = store.house {
                        weatherCard(house: house)
                        dailyProgressCard
                        modeSelector
                        if displayMode == .today {
                            followUpsSection
                            wateringSections
                            careRecommendationsSection
                            adviceSection
                        } else {
                            WateringCalendarView(store: store)
                        }
                    } else {
                        SaviaEmptyState(
                            icon: "house",
                            title: "Bienvenido a Savia",
                            message: "Empieza registrando tu casa en la pestaña Casa para recibir consejos de riego adaptados a tu clima.",
                            mood: .happy
                        )
                    }
                }
                .padding(SaviaSpacing.lg)
            }
            .background(SaviaColor.bg)
            .navigationTitle("Hoy")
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
        }
    }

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

    @ViewBuilder
    private var followUpsSection: some View {
        if !store.dueFollowUps.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Seguimientos pendientes")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)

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

    @ViewBuilder
    private func weatherCard(house: House) -> some View {
        let weather = store.weather ?? DailyWeatherSummary(
            temperatureCelsius: 14,
            expectedRainMillimetersTomorrow: 0,
            evapotranspirationMillimeters: 2.5
        )
        let atmosphere = store.currentAtmosphere()
        let period: SaviaSkyPeriod = switch atmosphere.timeOfDay {
        case .dawn: .dawn
        case .morning: .morning
        case .afternoon: .afternoon
        case .dusk: .dusk
        case .night: .night
        }
        let seasonTheme: SaviaSeasonTheme = switch atmosphere.season {
        case .spring: .spring
        case .summer: .summer
        case .autumn: .autumn
        case .winter: .winter
        }
        let mood: SaviaSproutMascot.Mood = {
            if atmosphere.timeOfDay == .night { return .sleepy }
            if store.plants.isEmpty { return .curious }
            if store.todayPlan.dueToday.isEmpty { return .celebrating }
            return .watering
        }()

        SaviaSkyHero(
            zoneLabel: house.location.zoneLabel,
            greeting: atmosphere.timeOfDay.greeting,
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
            temperatureCelsius: Int(weather.temperatureCelsius.rounded()),
            minTemperatureCelsius: Int(weather.minTemperatureCelsius.rounded()),
            maxTemperatureCelsius: Int(weather.maxTemperatureCelsius.rounded()),
            humidityPercent: weather.relativeHumidityPercent.map { Int($0.rounded()) },
            rainMillimeters: weather.expectedRainMillimetersTomorrow,
            mascotMood: mood
        )
    }

    @ViewBuilder
    private var dailyProgressCard: some View {
        let done = store.wateredTodayCount()
        let total = done + store.todayPlan.dueToday.count
        if !store.plants.isEmpty && total > 0 {
            let ratio = Double(done) / Double(total)
            SaviaCard(isCompact: true) {
                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    HStack {
                        Text(done == total ? "¡Todas regadas hoy!" : "Riego de hoy")
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                        Spacer()
                        Text("\(done) de \(total)")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(SaviaColor.primary)
                    }
                    SaviaProgressBar(value: ratio, label: "Progreso diario de riego")
                }
            }
        }
    }

    @ViewBuilder
    private var wateringSections: some View {
        let plan = store.todayPlan
        if store.plants.isEmpty {
            SaviaEmptyState(
                icon: "leaf",
                title: "Aún no tienes plantas",
                message: "Añade tu primera planta en la pestaña Plantas para ver cuándo y cuánto regarla."
            )
        } else if plan.dueToday.isEmpty && plan.postponedByRain.isEmpty {
            SaviaEmptyState(
                icon: "checkmark.circle",
                title: "Hoy no toca regar ninguna planta",
                message: upcomingMessage(for: plan.nextUpcomingDate),
                mood: .celebrating
            )
        } else {
            if !plan.dueToday.isEmpty {
                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                    HStack {
                        Text("Regar hoy · \(plan.dueToday.count)")
                            .font(SaviaTypography.headline)
                            .foregroundStyle(SaviaColor.text)
                        Spacer()
                        if plan.dueToday.count > 1 {
                            SaviaButton("Marcar todos", variant: .secondary, size: .compact, icon: "checkmark.circle") {
                                Task { try? await store.markAllDueTodayWatered() }
                            }
                            .accessibilityLabel("Marcar todos los riegos de hoy como hechos")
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
                        .foregroundStyle(SaviaColor.text)

                    ForEach(plan.postponedByRain) { task in
                        wateringRow(task: task, postponed: true)
                    }
                }
            }
        }
    }

    private func wateringRow(task: WateringTask, postponed: Bool) -> some View {
        SaviaCard(isCompact: true) {
            HStack(spacing: SaviaSpacing.sm) {
                NavigationLink {
                    PlantDetailView(store: store, plantID: task.plantID)
                } label: {
                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        Text(task.plantDisplayName)
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                        Text(postponed ? "\(task.roomName) · \(task.postponeReason ?? "Previsión de lluvia")" : task.roomName)
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)
                        if !postponed {
                            SaviaBadge("\(task.amountMilliliters) ml", tone: .water, icon: "drop.fill")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if !postponed {
                    SaviaButton("Tierra", variant: .ghost, size: .compact, icon: "hand.point.up") {
                        moistureCheckTarget = task
                    }
                    .accessibilityLabel("Comprobar sustrato de \(task.plantDisplayName)")
                }

                SaviaButton(
                    "Hecho",
                    variant: postponed ? .secondary : .primary,
                    size: .compact,
                    icon: "checkmark"
                ) {
                    Task { try? await store.markWatered(plantID: task.plantID) }
                }
                .accessibilityLabel(
                    postponed
                        ? "Regar \(task.plantDisplayName) igualmente"
                        : "Marcar \(task.plantDisplayName) como regada"
                )
            }
        }
    }

    @ViewBuilder
    private var careRecommendationsSection: some View {
        if !store.careRecommendations.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Abono y prevención")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)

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

    @ViewBuilder
    private var adviceSection: some View {
        let combined = store.environmentAdvice + store.relocationAdvice
        if !combined.isEmpty {
            VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                Text("Consejos")
                    .font(SaviaTypography.headline)
                    .foregroundStyle(SaviaColor.text)

                ForEach(Array(combined.enumerated()), id: \.offset) { _, item in
                    let fullMessage: String = {
                        if let suggested = item.suggestedRoomName {
                            return "\(item.message) Sugerencia: mover a \(suggested)."
                        }
                        return item.message
                    }()
                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        SaviaBanner(
                            variant: bannerVariant(for: item.kind),
                            title: adviceTitle(for: item.kind),
                            message: fullMessage,
                            icon: adviceIcon(for: item.kind)
                        )
                        if item.kind == .deployAwning || item.kind == .retractAwning {
                            SaviaButton(
                                item.kind == .deployAwning ? "Marcar toldo bajado" : "Marcar toldo recogido",
                                variant: .secondary,
                                size: .compact,
                                icon: "sun.haze"
                            ) {
                                Task { try? await store.toggleAwning(roomID: item.roomID) }
                            }
                        }
                    }
                }
            }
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
