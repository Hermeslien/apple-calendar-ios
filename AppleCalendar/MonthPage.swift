import SwiftUI

struct MonthPage: View {
    let monthID: Int
    let today: CalendarDay
    let selected: CalendarDay
    let onPick: (CalendarDay) -> Void
    let onAdd: () -> Void
    let onOpen: (CalendarEvent) -> Void
    let onOpenTab: (AppTab) -> Void

    var body: some View {
        ScrollView(.vertical) {
            VStack(spacing: 0) {
                ForEach(CalendarDay.weeks(ofMonthID: monthID), id: \.first) { week in
                    WeekRow(week: week, monthID: monthID, today: today, selected: selected, onPick: onPick)
                    Divider()
                }
                if selected.monthID == monthID {
                    selectedLine
                    DayAgenda(day: selected, onOpen: onOpen, onOpenTab: onOpenTab)
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
    }

    private var selectedLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "\(selected.month)月\(selected.day)日 星期\(selected.weekdayName)")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.text)
                .fixedSize()
            if selected == today {
                Text("今天").font(.system(size: 15, weight: .medium)).foregroundStyle(Theme.accent)
                    .fixedSize()
            }
            Text(Lunar.info(for: selected)?.line ?? "")
                .font(.system(size: 13))
                .foregroundStyle(Theme.dim)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .padding(.trailing, 44)
        .overlay(alignment: .trailing) {
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .medium))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .tint(Theme.accent)
            .accessibilityLabel("在\(selected.month)月\(selected.day)日新增行程")
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 14)
    }
}

private struct WeekRow: View {
    let week: [CalendarDay]
    let monthID: Int
    let today: CalendarDay
    let selected: CalendarDay
    let onPick: (CalendarDay) -> Void
    @Environment(CalendarStore.self) private var store

    private struct Chip: Identifiable {
        let id: String
        let name: String
        let column: Int
        let day: CalendarDay
    }

    private var chips: [Chip] {
        week.enumerated().flatMap { column, day in
            (Lunar.info(for: day)?.specials ?? []).map {
                Chip(id: "\(column)-\($0)", name: $0, column: column, day: day)
            }
        }
    }

    var body: some View {
        let chips = chips
        VStack(spacing: 3) {
            HStack(spacing: 0) {
                ForEach(week) { day in
                    Button { onPick(day) } label: {
                        DayCell(
                            day: day, inMonth: day.monthID == monthID,
                            isToday: day == today, isSelected: day == selected,
                            hasItems: store.hasItems(on: day), todoCount: store.openTodoCount(on: day)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            if !chips.isEmpty {
                ChipLayout {
                    ForEach(chips) { chip in
                        Button { onPick(chip.day) } label: { SpecialChip(name: chip.name) }
                            .buttonStyle(.plain)
                            .layoutValue(key: ChipColumn.self, value: chip.column)
                            .accessibilityHidden(true) // 日期格的標籤已包含
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
        .padding(.bottom, 5)
    }
}

private struct DayCell: View {
    let day: CalendarDay
    let inMonth: Bool
    let isToday: Bool
    let isSelected: Bool
    let hasItems: Bool
    let todoCount: Int

    var body: some View {
        let info = Lunar.info(for: day)
        let color = color(isHoliday: info?.isHoliday ?? false)
        VStack(spacing: 0) {
            Text(verbatim: "\(day.day)")
                .font(.system(size: 19, weight: isToday || isSelected ? .bold : .semibold).monospacedDigit())
            Text(info?.cellLabel ?? " ")
                .font(.system(size: isToday || isSelected ? 11 : 12))
                .fixedSize()
                .padding(.bottom, 1.5)
                .overlay(alignment: .bottom) {
                    if info?.isLunarMonthStart == true {
                        Rectangle()
                            .fill(isToday ? .white : Theme.todayRed)
                            .frame(height: 1.5)
                    }
                }
        }
        .foregroundStyle(color)
        .frame(width: 46, height: 46)
        .background {
            if isToday {
                Circle().fill(Theme.todayRed)
            } else if isSelected {
                Circle().fill(Theme.selectedDay)
            }
        }
        .overlay(alignment: .topTrailing) {
            if todoCount > 0 { TodoBadge(count: todoCount).offset(x: 2, y: -1) }
        }
        .padding(.bottom, 6)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "\(day.year)年\(day.month)月\(day.day)日 星期\(day.weekdayName)，\(info?.line ?? "")\(isToday ? "，今天" : "")\(hasItems ? "，有安排" : "")\(todoCount > 0 ? "，\(todoCount) 件待辦" : "")"
        )
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private func color(isHoliday: Bool) -> Color {
        if isToday { return .white }
        if !inMonth { return Theme.faint }
        if isHoliday { return Theme.accent }
        return day.isWeekend ? Theme.dim : Theme.text
    }
}

/// 節氣／節日淺藍膠囊。
private struct SpecialChip: View {
    let name: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .font(.system(size: 8))
                .foregroundStyle(.white)
                .frame(width: 16, height: 16)
                .background(Circle().fill(Theme.chipStar))
            Text(name)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.chipText)
        }
        .padding(.leading, 3)
        .padding(.trailing, 8)
        .padding(.vertical, 2)
        .background(Capsule().fill(Theme.chipBackground))
        .fixedSize()
    }
}

private struct ChipColumn: LayoutValueKey {
    static let defaultValue = 0
}

/// 膠囊從所屬日期欄開始往右延伸（不超出右緣）；與前一個重疊時換到下一列。
private struct ChipLayout: Layout {
    private let gap: CGFloat = 3

    private func frames(width: CGFloat, subviews: Subviews) -> [CGRect] {
        var lanes: [[CGRect]] = []
        return subviews.map { view in
            let size = view.sizeThatFits(.unspecified)
            let x = max(0, min(CGFloat(view[ChipColumn.self]) * width / 7, width - size.width))
            var frame = CGRect(origin: CGPoint(x: x, y: 0), size: size)
            let lane = lanes.firstIndex { lane in
                lane.allSatisfy { $0.maxX + gap <= frame.minX || frame.maxX + gap <= $0.minX }
            } ?? lanes.count
            if lane == lanes.count { lanes.append([]) }
            lanes[lane].append(frame)
            frame.origin.y = CGFloat(lane) * (size.height + gap)
            return frame
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: frames(width: width, subviews: subviews).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, frames(width: bounds.width, subviews: subviews)) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .unspecified)
        }
    }
}

/// 日期右上角的橘色待辦數量。
struct TodoBadge: View {
    let count: Int

    var body: some View {
        Text(verbatim: "\(min(count, 99))")
            .font(.system(size: 11, weight: .bold).monospacedDigit())
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .frame(minWidth: 17, minHeight: 17)
            .background(Capsule().fill(Theme.todo))
            .overlay(Capsule().strokeBorder(.white, lineWidth: 1))
            .fixedSize()
            .accessibilityHidden(true)
    }
}
