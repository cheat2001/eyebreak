import Foundation
import UserNotifications

class NotificationManager: ObservableObject {

    static let shared = NotificationManager()

    @Published var isAuthorized = false

    private let center = UNUserNotificationCenter.current()

    private init() {
        checkPermission()
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
            }
        }
        registerCategories()
    }

    func checkPermission() {
        center.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    private func registerCategories() {
        let skipAction = UNNotificationAction(identifier: "SKIP_BREAK", title: "Skip", options: .destructive)
        let startAction = UNNotificationAction(identifier: "START_BREAK", title: "Take Break", options: .foreground)
        let breakCategory = UNNotificationCategory(identifier: "BREAK_REMINDER", actions: [startAction, skipAction], intentIdentifiers: [])

        let drinkAction = UNNotificationAction(identifier: "DRINK_WATER", title: "Done!", options: [])
        let waterCategory = UNNotificationCategory(identifier: "WATER_REMINDER", actions: [drinkAction], intentIdentifiers: [])

        let blinkAction = UNNotificationAction(identifier: "BLINK_DONE", title: "Got it", options: [])
        let ambientCategory = UNNotificationCategory(identifier: "AMBIENT_REMINDER", actions: [blinkAction], intentIdentifiers: [])

        center.setNotificationCategories([breakCategory, waterCategory, ambientCategory])
    }

    // MARK: - Break Notifications

    func scheduleBreakNotification(in seconds: TimeInterval) {
        cancelBreakNotification()

        let content = UNMutableNotificationContent()
        content.title = "Time for a Break"
        content.body = "Look at something 20 feet away for 20 seconds."
        content.sound = .default
        content.categoryIdentifier = "BREAK_REMINDER"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "break_reminder", content: content, trigger: trigger)
        center.add(request)
    }

    func cancelBreakNotification() {
        center.removePendingNotificationRequests(withIdentifiers: ["break_reminder"])
    }

    // MARK: - Water Reminders

    func scheduleWaterReminder() {
        cancelWaterReminder()

        let settings = AppSettings.shared
        guard settings.waterReminderEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Stay Hydrated"
        if settings.useCustomWaterReminder && !settings.customWaterReminderMessage.isEmpty {
            content.body = settings.customWaterReminderMessage
        } else {
            content.body = "Time for a glass of water!"
        }
        content.sound = .default
        content.categoryIdentifier = "WATER_REMINDER"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: settings.waterReminderInterval, repeats: true)
        let request = UNNotificationRequest(identifier: "water_reminder", content: content, trigger: trigger)
        center.add(request)
    }

    func cancelWaterReminder() {
        center.removePendingNotificationRequests(withIdentifiers: ["water_reminder"])
    }

    // MARK: - Ambient Reminders

    func scheduleAmbientReminder() {
        cancelAmbientReminder()

        let settings = AppSettings.shared
        guard settings.ambientRemindersEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Eye Care Reminder"

        let messages = [
            "Blink slowly a few times to refresh your eyes",
            "Let your shoulders drop and unclench your jaw",
            "Look out of a window and let your focus drift",
            "Roll your neck gently from side to side",
            "Take a slow, deep breath in -- and out",
        ]

        if settings.useCustomReminder && !settings.customReminderMessage.isEmpty {
            content.body = settings.customReminderMessage
        } else {
            content.body = messages.randomElement() ?? messages[0]
        }
        content.sound = .default
        content.categoryIdentifier = "AMBIENT_REMINDER"

        let interval = TimeInterval(settings.ambientReminderIntervalMinutes * 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(60, interval), repeats: true)
        let request = UNNotificationRequest(identifier: "ambient_reminder", content: content, trigger: trigger)
        center.add(request)
    }

    func cancelAmbientReminder() {
        center.removePendingNotificationRequests(withIdentifiers: ["ambient_reminder"])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
