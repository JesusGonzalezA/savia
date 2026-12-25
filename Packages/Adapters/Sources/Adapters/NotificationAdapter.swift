import Domain
import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

/// Programador en memoria para tests unitarios, E2E y ejecución en Linux (@REQ-103).
public actor InMemoryNotificationScheduler: NotificationScheduler {
    private var settings: DailyReminderSettings
    private let simulatedDenied: Bool
    public private(set) var scheduledCount: Int = 0
    public private(set) var scheduledBody: String?
    public private(set) var scheduledDays: [ScheduledNotificationDay] = []

    public init(
        initialSettings: DailyReminderSettings = DailyReminderSettings(),
        simulatedDenied: Bool = false
    ) {
        self.settings = initialSettings
        self.simulatedDenied = simulatedDenied
    }

    public func loadSettings() -> DailyReminderSettings {
        settings
    }

    public func updateSettings(
        _ settings: DailyReminderSettings,
        pendingTodayCount: Int
    ) -> NotificationAuthorizationStatus {
        if settings.isEnabled && simulatedDenied {
            self.settings = DailyReminderSettings(
                isEnabled: false,
                hour: settings.hour,
                minute: settings.minute
            )
            scheduledCount = 0
            scheduledBody = nil
            scheduledDays = []
            return .denied
        }
        self.settings = settings
        syncPendingCount(pendingTodayCount)
        return settings.isEnabled ? .authorized : .notDetermined
    }

    public func syncPendingCount(_ count: Int) {
        guard settings.isEnabled, count > 0 else {
            scheduledCount = 0
            scheduledBody = nil
            scheduledDays = []
            return
        }
        scheduledCount = 1
        scheduledBody = count == 1
            ? "Tienes 1 planta por regar hoy"
            : "Tienes \(count) plantas por regar hoy"
        scheduledDays = [ScheduledNotificationDay(date: .now, count: count)]
    }

    public func syncUpcomingSchedule(_ days: [ScheduledNotificationDay]) async {
        guard settings.isEnabled else {
            scheduledCount = 0
            scheduledBody = nil
            scheduledDays = []
            return
        }
        let validDays = days.filter { $0.count > 0 }
        scheduledDays = validDays
        scheduledCount = validDays.count
        if let first = validDays.first {
            scheduledBody = first.count == 1
                ? "Tienes 1 planta por regar hoy"
                : "Tienes \(first.count) plantas por regar hoy"
        } else {
            scheduledBody = nil
        }
    }
}

#if canImport(UserNotifications)
/// Programador real de notificaciones locales diarias con `UNUserNotificationCenter` (@REQ-103).
public actor LocalNotificationScheduler: NotificationScheduler {
    private static let settingsKey = "dev.savia.dailyReminderSettings"
    private static let reminderPrefix = "dev.savia.daily-watering-reminder"
    private static let maxScheduledDays = 14

    public init() {}

    public func loadSettings() -> DailyReminderSettings {
        guard let data = UserDefaults.standard.data(forKey: Self.settingsKey),
              let decoded = try? JSONDecoder().decode(DailyReminderSettings.self, from: data) else {
            return DailyReminderSettings()
        }
        return decoded
    }

    public func updateSettings(
        _ settings: DailyReminderSettings,
        pendingTodayCount: Int
    ) async -> NotificationAuthorizationStatus {
        let center = UNUserNotificationCenter.current()
        if !settings.isEnabled {
            save(settings)
            await removeAllScheduledReminders(in: center)
            return .notDetermined
        }

        let current = await center.notificationSettings()
        let status: NotificationAuthorizationStatus
        switch current.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            status = .authorized
        case .denied:
            status = .denied
        case .notDetermined:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            status = granted ? .authorized : .denied
        @unknown default:
            status = .denied
        }

        guard status == .authorized else {
            var disabled = settings
            disabled.isEnabled = false
            save(disabled)
            await removeAllScheduledReminders(in: center)
            return .denied
        }

        save(settings)
        await syncPendingCount(pendingTodayCount)
        return .authorized
    }

    public func syncPendingCount(_ count: Int) async {
        let today = Calendar.current.startOfDay(for: .now)
        let schedule = count > 0 ? [ScheduledNotificationDay(date: today, count: count)] : []
        await syncUpcomingSchedule(schedule)
    }

    public func syncUpcomingSchedule(_ days: [ScheduledNotificationDay]) async {
        let center = UNUserNotificationCenter.current()
        await removeAllScheduledReminders(in: center)

        let settings = loadSettings()
        guard settings.isEnabled else { return }

        let authStatus = await center.notificationSettings().authorizationStatus
        guard Self.isAuthorized(authStatus) else {
            return
        }

        let calendar = Calendar.current
        let now = Date()
        let upcoming = days
            .filter { $0.count > 0 }
            .sorted { $0.date < $1.date }
            .prefix(Self.maxScheduledDays)

        for entry in upcoming {
            var components = calendar.dateComponents([.year, .month, .day], from: entry.date)
            components.hour = settings.hour
            components.minute = settings.minute
            components.second = 0

            guard let fireDate = calendar.date(from: components), fireDate > now else {
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = "Riego de hoy · Savia"
            content.body = entry.count == 1
                ? "Tienes 1 planta por regar hoy"
                : "Tienes \(entry.count) plantas por regar hoy"
            content.sound = .default

            let dayStamp = "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
            let identifier = "\(Self.reminderPrefix).\(dayStamp)"
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }

    private static func isAuthorized(_ status: UNAuthorizationStatus) -> Bool {
        #if os(iOS)
        return status == .authorized || status == .provisional || status == .ephemeral
        #else
        return status == .authorized || status == .provisional
        #endif
    }

    private func removeAllScheduledReminders(in center: UNUserNotificationCenter) async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending
            .map(\.identifier)
            .filter { $0 == Self.reminderPrefix || $0.hasPrefix("\(Self.reminderPrefix).") }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private func save(_ settings: DailyReminderSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: Self.settingsKey)
        }
    }
}
#endif
