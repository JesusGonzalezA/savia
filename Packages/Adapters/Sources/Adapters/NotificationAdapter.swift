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
            return
        }
        scheduledCount = 1
        scheduledBody = count == 1
            ? "Tienes 1 planta por regar hoy"
            : "Tienes \(count) plantas por regar hoy"
    }
}

#if canImport(UserNotifications)
/// Programador real de notificaciones locales diarias con `UNUserNotificationCenter` (@REQ-103).
public actor LocalNotificationScheduler: NotificationScheduler {
    private static let settingsKey = "dev.savia.dailyReminderSettings"
    private static let reminderIdentifier = "dev.savia.daily-watering-reminder"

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
            center.removePendingNotificationRequests(withIdentifiers: [Self.reminderIdentifier])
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
            center.removePendingNotificationRequests(withIdentifiers: [Self.reminderIdentifier])
            return .denied
        }

        save(settings)
        await syncPendingCount(pendingTodayCount)
        return .authorized
    }

    public func syncPendingCount(_ count: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderIdentifier])

        let settings = loadSettings()
        guard settings.isEnabled, count > 0 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Riego de hoy · Savia"
        content.body = count == 1
            ? "Tienes 1 planta por regar hoy"
            : "Tienes \(count) plantas por regar hoy"
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = settings.hour
        dateComponents.minute = settings.minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.reminderIdentifier,
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    private func save(_ settings: DailyReminderSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: Self.settingsKey)
        }
    }
}
#endif
