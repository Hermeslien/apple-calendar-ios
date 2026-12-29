import SwiftUI

enum AppTab: Hashable {
    case calendar, todo, countdown, reminder

    var color: Color {
        switch self {
        case .calendar: Theme.accent
        case .todo: Theme.todo
        case .countdown: Theme.countdown
        case .reminder: Theme.reminder
        }
    }
}

struct RootView: View {
    @Environment(CalendarStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = AppTab.calendar
    @State private var today: CalendarDay
    @State private var selected: CalendarDay

    init() {
        let today = CalendarDay.today
        _today = State(initialValue: today)
        _selected = State(initialValue: today)
    }

    /// 已在行事曆時再點一次行事曆 tab：回到今天。
    private var tabSelection: Binding<AppTab> {
        Binding(
            get: { tab },
            set: { new in
                if new == .calendar, tab == .calendar {
                    refreshToday()
                    selected = today
                }
                tab = new
            }
        )
    }

    var body: some View {
        @Bindable var store = store
        TabView(selection: tabSelection) {
            CalendarScreen(today: today, selected: $selected, onOpenTab: { tab = $0 })
                .tabItem {
                    Label {
                        Text("行事曆")
                    } icon: {
                        Image(uiImage: TodayIcon.image(for: today)).renderingMode(.original)
                    }
                    .accessibilityLabel("行事曆，今天星期\(today.weekdayName)\(today.day)日")
                }
                .tag(AppTab.calendar)
            TodoScreen(today: today)
                .tabItem { Label("待辦", systemImage: "list.bullet") }
                .badge(store.openTodoCount)
                .tag(AppTab.todo)
            CountdownScreen(today: today)
                .tabItem { Label("倒數", systemImage: "hourglass") }
                .tag(AppTab.countdown)
            ReminderScreen(today: today)
                .tabItem { Label("提醒", systemImage: "bell") }
                .badge(store.openReminderCount)
                .tag(AppTab.reminder)
        }
        .tint(tab.color)
        .alert("行事曆", isPresented: Binding(
            get: { store.problem != nil }, set: { if !$0 { store.problem = nil } }
        )) {
            Button("好", role: .cancel) {}
        } message: {
            Text(store.problem ?? "")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshToday()
                store.syncNotifications()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .receive(on: DispatchQueue.main)
        ) { _ in refreshToday() }
        .onReceive(
            NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
        ) { _ in refreshToday() }
    }

    private func refreshToday() {
        let now = CalendarDay.today
        guard now != today else { return }
        // 正在看「今天」就跟著換日；特意選的其他日期不動。
        if selected == today { selected = now }
        today = now
    }
}

/// 行事曆 tab 的今天徽章：圓圈內「週二／29」，平日黑字，週末與國定假日紅字。
@MainActor
enum TodayIcon {
    private static var cached: (day: CalendarDay, image: UIImage)?

    static func image(for today: CalendarDay) -> UIImage {
        if let cached, cached.day == today { return cached.image }
        let isOff = today.isWeekend || (Lunar.info(for: today)?.isHoliday ?? false)
        let color = UIColor(isOff ? Theme.accent : Theme.text)
        let size = CGSize(width: 32, height: 32)
        let image = UIGraphicsImageRenderer(size: size).image { _ in
            let circle = UIBezierPath(ovalIn: CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5))
            UIColor.white.setFill()
            circle.fill()
            UIColor(Theme.border).setStroke()
            circle.lineWidth = 1
            circle.stroke()

            func draw(_ text: String, font: UIFont, centerY: CGFloat) {
                let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
                let box = string.size()
                string.draw(at: CGPoint(x: (size.width - box.width) / 2, y: centerY - box.height / 2))
            }
            draw("週" + today.weekdayName, font: .systemFont(ofSize: 8, weight: .medium), centerY: 8.5)
            draw("\(today.day)", font: .monospacedDigitSystemFont(ofSize: 16, weight: .bold), centerY: 19.5)
        }.withRenderingMode(.alwaysOriginal)
        cached = (today, image)
        return image
    }
}
