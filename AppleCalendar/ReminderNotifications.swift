import UserNotifications

/// 有設定時間的提醒與有設定提示的行程，到時發出本機通知。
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

    /// iOS 每個 App 最多保留 64 則待發通知。
    private static let limit = 64

    /// 重排所有待發通知：持續重複的先排（各佔一則），其餘取最近的。
    static func sync(events: [CalendarEvent], reminders: [ReminderItem], now: Date = Date()) {
        var repeating: [UNNotificationRequest] = []
        var single: [(date: Date, request: UNNotificationRequest)] = []

        for item in reminders where !item.done {
            guard let time = item.time else { continue }
            let date = item.day.date(minutes: time)
            guard date > now else { continue }
            single.append((date, request(
                id: "reminder-\(item.id)", title: item.title, body: item.note ?? "",
                when: components(day: item.day, minutes: time), repeats: false)))
        }

        for event in events {
            guard let first = alertMoment(of: event, on: event.day) else { continue }
            let body = alertBody(of: event)

            // 每天、每週：第一次提示之前不會再遇到同一時刻時，用一則持續重複的通知。
            let period: Int? = event.repeats == .daily ? 1 : event.repeats == .weekly ? 7 : nil
            if let period, first.day.adding(days: -period).date(minutes: first.minutes) <= now {
                var when = DateComponents(hour: first.minutes / 60, minute: first.minutes % 60)
                if event.repeats == .weekly { when.weekday = first.day.weekday + 1 }
                repeating.append(request(
                    id: "event-\(event.id)", title: event.title, body: body, when: when, repeats: true))
                continue
            }

            // 其餘逐次排入接下來的幾次。
            for day in upcomingDays(of: event, from: CalendarDay(date: now)) {
                guard let moment = alertMoment(of: event, on: day) else { continue }
                let date = moment.day.date(minutes: moment.minutes)
                guard date > now else { continue }
                single.append((date, request(
                    id: "event-\(event.id)-\(day.dayNumber)", title: event.title, body: body,
                    when: components(day: moment.day, minutes: moment.minutes), repeats: false)))
            }
        }

        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let fixed = repeating.prefix(limit)
        fixed.forEach { center.add($0) }
        single.sorted { $0.date < $1.date }.prefix(limit - fixed.count).forEach { center.add($0.request) }
    }

    /// 某次行程的提示時刻；可能落在前一天。
    private static func alertMoment(
        of event: CalendarEvent, on day: CalendarDay
    ) -> (day: CalendarDay, minutes: Int)? {
        guard let time = event.time, let alert = event.alert else { return nil }
        let total = day.dayNumber * 1_440 + time - alert
        let minutes = ((total % 1_440) + 1_440) % 1_440
        return (CalendarDay(dayNumber: (total - minutes) / 1_440), minutes)
    }

    private static func alertBody(of event: CalendarEvent) -> String {
        let isDayBefore = (event.alert ?? 0) > (event.time ?? 0)
        let time = (isDayBefore ? "明天 " : "") + (event.timeText ?? "")
        return [time, event.location].compactMap { $0 }.joined(separator: " · ")
    }

    /// 從今天起接下來幾次的日期。2 月 29 日最久可能隔 8 年。
    private static func upcomingDays(of event: CalendarEvent, from today: CalendarDay) -> [CalendarDay] {
        if event.repeats == .never { return event.day >= today ? [event.day] : [] }
        let count = event.repeats == .yearly ? 2 : 7
        var days: [CalendarDay] = []
        var day = max(event.day, today)
        for _ in 0..<3_000 where days.count < count {
            if event.occurs(on: day) { days.append(day) }
            day = day.adding(days: 1)
        }
        return days
    }

    private static func components(day: CalendarDay, minutes: Int) -> DateComponents {
        DateComponents(
            year: day.year, month: day.month, day: day.day, hour: minutes / 60, minute: minutes % 60)
    }

    private static func request(
        id: String, title: String, body: String, when: DateComponents, repeats: Bool
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var when = when
        when.calendar = Calendar(identifier: .gregorian)
        return UNNotificationRequest(
            identifier: id, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: repeats))
    }
}
