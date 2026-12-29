import SwiftUI

@main
struct AppleCalendarApp: App {
    @State private var store = CalendarStore()

    init() { ReminderNotifications.activate() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(\.locale, Locale(identifier: "zh_Hant_TW@hours=h23"))
                .environment(\.calendar, CalendarDay.gregorian)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xff) / 255,
            green: Double(hex >> 8 & 0xff) / 255,
            blue: Double(hex & 0xff) / 255
        )
    }
}

/// 色票取自 apple-calendar-clone 的淺色主題。
enum Theme {
    static let accent = Color(hex: 0xD92C20)
    static let accentSoft = Color(hex: 0xFFE7E6)
    static let todayRed = Color(hex: 0xFF3B30)
    static let text = Color.black
    static let dim = Color(hex: 0x6E6E73)
    static let faint = Color(hex: 0xAEAEB2)
    static let border = Color(hex: 0xC6C6C8)
    static let sectionBackground = Color(hex: 0xF2F2F7)
    static let selectedDay = Color(hex: 0xE5E5EA)
    static let chipBackground = Color(hex: 0xC9E9FD)
    static let chipText = Color(hex: 0x0A5A94)
    static let chipStar = Color(hex: 0x1293E8)
    static let todo = Color(hex: 0xC93400)
    static let todoBright = Color(hex: 0xFF9500)
    static let countdown = Color(hex: 0x8944AB)
    static let countdownBright = Color(hex: 0xAF52DE)
    static let reminder = Color(hex: 0x0066CC)
    static let reminderBright = Color(hex: 0x007AFF)
}
