import UserNotifications

/// 有設定時間的提醒，到時發出本機通知。
enum ReminderNotifications {
    /// App 在前景時也顯示橫幅。
    private final class Presenter: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(
            _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
        ) {
            completionHandler([.banner, .list, .sound])
        }
    }

    private static let presenter = Presenter()

    static func activate() {
        UNUserNotificationCenter.current().delegate = presenter
    }

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// 依目前的提醒重排所有待發通知。iOS 每個 App 最多保留 64 則，取最近的。
    static func sync(_ reminders: [ReminderItem], now: Date = Date()) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let upcoming = reminders
            .compactMap { r in r.time.map { (item: r, date: r.day.date(minutes: $0)) } }
            .filter { !$0.item.done && $0.date > now }
            .sorted { $0.date < $1.date }
            .prefix(64)
        for (item, _) in upcoming {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.note ?? ""
            content.sound = .default
            var when = DateComponents(
                year: item.day.year, month: item.day.month, day: item.day.day,
                hour: item.time! / 60, minute: item.time! % 60)
            when.calendar = Calendar(identifier: .gregorian)
            center.add(UNNotificationRequest(
                identifier: "reminder-\(item.id)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }
}
