import Foundation
import UserNotifications

enum Notifier {
    private static let id = "deepwork.phase-end"
    private static var asked = false

    static func requestAuthorizationIfNeeded() {
        guard !asked else { return }
        asked = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func schedule(at date: Date, finishing phase: Phase) {
        let content = UNMutableNotificationContent()
        switch phase {
        case .focus:
            content.title = "Focus session complete"
            content.body = "Nice work. Time for a break."
        case .shortBreak, .longBreak:
            content.title = "Break's over"
            content.body = "Ready for the next focus session?"
        }
        content.sound = .default
        let interval = max(1, date.timeIntervalSinceNow)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}
