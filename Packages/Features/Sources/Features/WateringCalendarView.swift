import DesignSystem
import Domain
import SwiftUI

/// Calendario mensual de riego proyectado (@REQ-102).
/// Muestra cada día con icono de gota y contador (sin depender solo del color) y detalle al tocarlo.
struct WateringCalendarView: View {
    let store: GardenStore
    let usesSoilBackground: Bool

    @State private var displayedMonth: Date
    @State private var selectedDate: Date

    private let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2 // Lunes
        cal.locale = Locale(identifier: "es_ES")
        return cal
    }()

    private let weekdaySymbols = ["L", "M", "X", "J", "V", "S", "D"]

    init(store: GardenStore, usesSoilBackground: Bool = false) {
        self.store = store
        self.usesSoilBackground = usesSoilBackground
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: Date())
        _displayedMonth = State(initialValue: today)
        _selectedDate = State(initialValue: today)
    }

    var body: some View {
        let schedule = store.wateringSchedule(days: 90)
        let today = calendar.startOfDay(for: Date())
        let cells = monthCells(for: displayedMonth)
        let selectedEvents = schedule[calendar.startOfDay(for: selectedDate)] ?? []

        VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
            SaviaCard(isCompact: true) {
                VStack(spacing: SaviaSpacing.md) {
                    monthHeader

                    HStack(spacing: SaviaSpacing.xs) {
                        ForEach(weekdaySymbols, id: \.self) { symbol in
                            Text(symbol)
                                .font(SaviaTypography.caption)
                                .foregroundStyle(SaviaColor.textMuted)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: SaviaSpacing.xs), count: 7),
                        spacing: SaviaSpacing.xs
                    ) {
                        ForEach(Array(cells.enumerated()), id: \.offset) { _, date in
                            if let date {
                                let dayStart = calendar.startOfDay(for: date)
                                let count = schedule[dayStart]?.count ?? 0
                                dayCell(
                                    date: dayStart,
                                    eventCount: count,
                                    isSelected: calendar.isDate(dayStart, inSameDayAs: selectedDate),
                                    isToday: calendar.isDate(dayStart, inSameDayAs: today)
                                )
                            } else {
                                Color.clear
                                    .frame(minHeight: SaviaTouchTarget.minSize)
                            }
                        }
                    }
                }
            }

            selectedDaySection(events: selectedEvents, isToday: calendar.isDate(selectedDate, inSameDayAs: today))
        }
    }

    private var monthHeader: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(SaviaColor.surfaceSubtle, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mes anterior")

            Spacer()

            Text(monthTitle(for: displayedMonth))
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)

            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(SaviaColor.surfaceSubtle, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mes siguiente")
        }
    }

    private func dayCell(date: Date, eventCount: Int, isSelected: Bool, isToday: Bool) -> some View {
        let dayNumber = calendar.component(.day, from: date)
        let spokenDate = formattedDate(date)
        let spokenCount = eventCount == 0 ? "sin riegos" : (eventCount == 1 ? "1 riego" : "\(eventCount) riegos")

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 2) {
                Text("\(dayNumber)")
                    .font(isToday || isSelected ? SaviaTypography.bodyStrong : SaviaTypography.subhead)
                    .foregroundStyle(isSelected ? SaviaColor.surface : SaviaColor.text)

                if eventCount > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 8))
                            .accessibilityHidden(true)
                        Text("\(eventCount)")
                            .font(SaviaTypography.caption)
                    }
                    .foregroundStyle(isSelected ? SaviaColor.surface : SaviaColor.water)
                } else {
                    Color.clear.frame(height: 12)
                }
            }
            .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.minSize)
            .background(
                isSelected ? SaviaColor.primary : (isToday ? SaviaColor.surfaceSubtle : Color.clear),
                in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
            )
            .overlay {
                if isToday && !isSelected {
                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        .strokeBorder(SaviaColor.primary, lineWidth: SaviaBorder.standard)
                }
            }
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(spokenDate), \(spokenCount)")
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        }
        .buttonStyle(.plain)
    }

    private func selectedDaySection(events: [ScheduledWateringEvent], isToday: Bool) -> some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            Text(isToday ? "Hoy · \(formattedDate(selectedDate))" : formattedDate(selectedDate))
                .font(SaviaTypography.headline)
                .foregroundStyle(usesSoilBackground ? SaviaColor.onSoil : SaviaColor.text)

            if events.isEmpty {
                SaviaCard(isCompact: true, isSubtle: true) {
                    Text("No hay riegos previstos para este día.")
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)
                }
            } else {
                ForEach(events) { event in
                    SaviaCard(isCompact: true) {
                        HStack(spacing: SaviaSpacing.md) {
                            NavigationLink {
                                PlantDetailView(store: store, plantID: event.plantID)
                            } label: {
                                HStack(spacing: SaviaSpacing.sm) {
                                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                                        Text(event.plantDisplayName)
                                            .font(SaviaTypography.bodyStrong)
                                            .foregroundStyle(SaviaColor.text)
                                        Text("\(event.roomName) · Cada \(event.intervalDays) días")
                                            .font(SaviaTypography.subhead)
                                            .foregroundStyle(SaviaColor.textMuted)
                                        SaviaBadge("\(event.amountMilliliters) ml", tone: .water, icon: "drop.fill")
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                    Image(systemName: "chevron.right")
                                        .font(SaviaTypography.caption)
                                        .foregroundStyle(SaviaColor.textMuted)
                                        .accessibilityHidden(true)
                                }
                                .contentShape(Rectangle())
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Ver ficha de \(event.plantDisplayName), \(event.roomName), \(event.amountMilliliters) mililitros")
                            }
                            .buttonStyle(.plain)

                            if isToday {
                                SaviaButton("Hecho", size: .compact, icon: "checkmark") {
                                    Task { try? await store.markWatered(plantID: event.plantID) }
                                }
                                .accessibilityLabel("Marcar \(event.plantDisplayName) como regada")
                            }
                        }
                    }
                }
            }
        }
    }

    private func shiftMonth(by offset: Int) {
        if let next = calendar.date(byAdding: .month, value: offset, to: displayedMonth) {
            displayedMonth = next
        }
    }

    private func monthCells(for monthDate: Date) -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate),
              let daysRange = calendar.range(of: .day, in: .month, for: monthDate) else {
            return []
        }
        let firstDay = monthInterval.start
        let weekday = calendar.component(.weekday, from: firstDay)
        // Convertir domingo=1..sábado=7 a índice lunes=0..domingo=6.
        let leadingBlanks = (weekday + 5) % 7
        var result: [Date?] = Array(repeating: nil, count: leadingBlanks)

        for dayOffset in 0..<daysRange.count {
            result.append(calendar.date(byAdding: .day, value: dayOffset, to: firstDay))
        }
        while result.count % 7 != 0 {
            result.append(nil)
        }
        return result
    }

    private func monthTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateFormat = "LLLL yyyy"
        return formatter.string(from: date).capitalized
    }

    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
