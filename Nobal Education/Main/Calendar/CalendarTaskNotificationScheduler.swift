import Foundation
import UserNotifications

enum CalendarTaskNotificationScheduler {
    static func schedule(title: String, fireDate: Date) {
        guard fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Напоминание"
        content.body = title
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let id = "task-\(UUID().uuidString)"
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        )
    }
}
