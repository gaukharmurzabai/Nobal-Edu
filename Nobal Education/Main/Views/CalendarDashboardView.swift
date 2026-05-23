import SwiftData
import SwiftUI

private enum CalendarDashboardConfig {
    static var startOfCurrentMonth: Date {
        let comp = AppCalendar.ru.dateComponents([.year, .month], from: Date.now)
        return AppCalendar.ru.date(from: comp) ?? Date.now
    }

    static var todayDay: Int {
        AppCalendar.ru.component(.day, from: .now)
    }
}

/// Второй экран (таб «Календарь»): дашборд по макету; события сетки — `GET /api/v1/calendar` через `MainDashboardStore`.
struct CalendarDashboardView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @State private var displayedMonth: Date = CalendarDashboardConfig.startOfCurrentMonth
    @State private var selectedDay: Int = CalendarDashboardConfig.todayDay
    @State private var presentedScheduleDay: PresentedScheduleDay?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                CalendarPageHeader(
                    displayedMonth: $displayedMonth,
                    selectedDay: $selectedDay
                )

                UrgentTodaySection(store: mainDashboard)

                MonthlyOverviewSection(store: mainDashboard)

                RemindersSection(
                    store: mainDashboard,
                    auth: auth,
                    onOpenDay: { date in
                        presentedScheduleDay = PresentedScheduleDay(date: date)
                    }
                )

                UpcomingDeadlinesSection(store: mainDashboard)

                PrepTipsSectionView(serverTip: mainDashboard.prepTipFromServer)

                MonthCalendarWidget(
                    month: displayedMonth,
                    selectedDay: selectedDay,
                    markedDays: mainDashboard.markedDaysContainingTasksOrEvents(in: displayedMonth),
                    onDaySelected: { day in
                        selectedDay = day
                        if let date = AppCalendar.date(in: displayedMonth, day: day) {
                            presentedScheduleDay = PresentedScheduleDay(date: date)
                        }
                    }
                )

                QuickNotesSection()
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .mainTabBottomPadding()
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DS.ColorToken.surface)
        .refreshable {
            await mainDashboard.refreshIfPossible(auth: auth)
        }
        .sheet(item: $presentedScheduleDay) { item in
            CalendarDayScheduleView(date: item.date)
                .environmentObject(auth)
                .environmentObject(mainDashboard)
        }
    }
}

private struct PresentedScheduleDay: Identifiable {
    let date: Date
    var id: TimeInterval { date.timeIntervalSinceReferenceDate }
}

// MARK: - Header

private struct CalendarPageHeader: View {
    @Binding var displayedMonth: Date
    @Binding var selectedDay: Int

    private static let titleFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM yyyy"
        return f
    }()

    private var titleDate: Date? {
        AppCalendar.date(in: displayedMonth, day: selectedDay)
    }

    var body: some View {
        HStack {
            Button(action: shiftDay(-1)) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.75))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            Spacer()

            if let titleDate {
                Text(Self.titleFormatter.string(from: titleDate).capitalized)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary)
            }

            Spacer()

            Button(action: shiftDay(1)) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.75))
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private func shiftDay(_ delta: Int) -> () -> Void {
        {
            let c = AppCalendar.ru
            guard let base = titleDate else { return }
            if let next = c.date(byAdding: .day, value: delta, to: base) {
                selectedDay = c.component(.day, from: next)
                displayedMonth = next
            }
        }
    }
}

// MARK: - Urgent today

private struct UrgentTodaySection: View {
    @ObservedObject var store: MainDashboardStore

    private var progress: (completed: Int, total: Int) {
        store.urgentTodayProgress
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Text(CalendarCopy.urgentToday)
                    .font(.system(size: 18, weight: .medium))
                if !store.urgentTodayItems.isEmpty {
                    Circle()
                        .fill(Color.red.opacity(0.85))
                        .frame(width: 8, height: 8)
                }
                Spacer()
                if progress.total > 0 {
                    Text(CalendarCopy.urgentProgress(done: progress.completed, total: progress.total))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
            }

            if progress.total > 0 {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(DS.ColorToken.progressTrack)
                            .frame(height: 6)
                        Capsule()
                            .fill(DS.ColorToken.primaryBlue)
                            .frame(
                                width: geo.size.width * CGFloat(progress.completed) / CGFloat(max(progress.total, 1)),
                                height: 6
                            )
                    }
                }
                .frame(height: 6)
            }

            if store.urgentTodayItems.isEmpty {
                Text("На сегодня срочных задач нет")
                    .font(.system(size: 14))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.urgentTodayItems) { item in
                            urgentCard(
                                label: item.label,
                                labelColor: item.isDeadline ? Color.red.opacity(0.9) : DS.ColorToken.primaryBlue,
                                bg: item.isDeadline ? Color.red.opacity(0.1) : DS.ColorToken.primaryBlue.opacity(0.1),
                                title: item.title
                            )
                        }
                    }
                }
            }
        }
    }

    private func urgentCard(label: String, labelColor: Color, bg: Color, title: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(labelColor)
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)
        }
        .padding(14)
        .frame(width: 160, alignment: .leading)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Monthly overview

private struct MonthlyOverviewSection: View {
    @ObservedObject var store: MainDashboardStore

    var body: some View {
        let stats = store.monthlyOverviewStats
        VStack(alignment: .leading, spacing: 14) {
            Text(CalendarCopy.monthlyOverview)
                .font(.system(size: 18, weight: .medium))

            HStack(spacing: 0) {
                statColumn(value: "\(stats.studyHours)", caption: CalendarCopy.studyHours, valueColor: DS.ColorToken.primaryBlue)
                statColumn(value: "\(stats.tasksDone)", caption: CalendarCopy.tasksSubmitted, valueColor: Color.green.opacity(0.85))
                statColumn(value: "\(stats.exams)", caption: CalendarCopy.exams, valueColor: Color.red.opacity(0.85))
            }
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity)
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 3)
        }
    }

    private func statColumn(value: String, caption: String, valueColor: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(valueColor)
            Text(caption)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Reminders

private struct RemindersSection: View {
    @ObservedObject var store: MainDashboardStore
    @ObservedObject var auth: AuthStore
    var onOpenDay: (Date) -> Void

    var body: some View {
        let items = store.reminderItems
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(CalendarCopy.reminders)
                    .font(.system(size: 18, weight: .medium))
                if !items.isEmpty {
                    Text("\(items.count)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.red.opacity(0.9))
                        .clipShape(Capsule())
                }
                Spacer()
            }

            if items.isEmpty {
                Text("Нет ближайших напоминаний")
                    .font(.system(size: 14))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        reminderRow(
                            item: item,
                            iconTint: tint(for: item.iconTint),
                            iconBG: tint(for: item.iconTint).opacity(0.12)
                        )
                        if index < items.count - 1 {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
                .background(DS.ColorToken.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 3)
            }
        }
    }

    private func tint(for key: String) -> Color {
        switch key {
        case "red": return Color.red.opacity(0.85)
        case "orange": return Color.orange.opacity(0.9)
        default: return DS.ColorToken.primaryBlue
        }
    }

    private func reminderRow(
        item: MainDashboardStore.ReminderItem,
        iconTint: Color,
        iconBG: Color
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: item.icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(iconTint)
                .frame(width: 44, height: 44)
                .background(iconBG)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.system(size: 15, weight: .medium))
                Text(item.subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            Spacer(minLength: 8)

            Button {
                if item.isTask {
                    Task { await store.completeReminderTask(auth: auth, taskId: item.id) }
                } else if let date = item.scheduleDate {
                    onOpenDay(date)
                }
            } label: {
                Text(item.action)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
    }
}

// MARK: - Deadlines carousel

private struct UpcomingDeadlinesSection: View {
    @ObservedObject var store: MainDashboardStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(CalendarCopy.upcomingDeadlines)
                .font(.system(size: 18, weight: .medium))

            if store.upcomingDeadlineCards.isEmpty {
                Text("Дедлайны появятся после добавления задач и событий")
                    .font(.system(size: 14))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(store.upcomingDeadlineCards) { card in
                            deadlineCard(
                                badge: card.badge,
                                title: card.title,
                                subtitle: card.subtitle,
                                checks: card.checks
                            )
                        }
                    }
                }
            }
        }
    }

    private func deadlineCard(
        badge: String,
        title: String,
        subtitle: String,
        checks: [(String, Bool)]
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(badge)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.red.opacity(0.9))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.red.opacity(0.12))
                .clipShape(Capsule())

            Text(title)
                .font(.system(size: 17, weight: .medium))
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(DS.ColorToken.textSecondary)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(checks.enumerated()), id: \.offset) { _, item in
                    HStack(spacing: 8) {
                        Image(systemName: item.1 ? "checkmark.square.fill" : "square")
                            .font(.system(size: 18, weight: .regular))
                            .foregroundStyle(item.1 ? Color.green.opacity(0.85) : DS.ColorToken.textSecondary)
                        Text(item.0)
                            .font(.system(size: 14, weight: .medium))
                    }
                }
            }

            if !checks.isEmpty {
                GeometryReader { geo in
                    let fraction = CGFloat(checks.filter(\.1).count) / CGFloat(checks.count)
                    ZStack(alignment: .leading) {
                        Capsule().fill(DS.ColorToken.progressTrack).frame(height: 5)
                        Capsule()
                            .fill(DS.ColorToken.primaryBlue)
                            .frame(width: geo.size.width * fraction, height: 5)
                    }
                }
                .frame(height: 5)
                .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(width: 260, alignment: .leading)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
    }
}

// MARK: - Tips (SwiftData — API endpoint жоқ)

private struct PrepTipsSectionView: View {
    let serverTip: (title: String, body: String)?
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PrepTip.sortOrder) private var tips: [PrepTip]

    private var active: PrepTip? { tips.first }

    var body: some View {
        Group {
            if let server = serverTip {
                tipCard(title: server.title, body: server.body)
            } else if let tip = active {
                tipCard(title: tip.title, body: tip.body)
            }
        }
        .task {
            LocalContentStore.seedPrepTipsIfNeeded(context: modelContext)
        }
    }

    private func tipCard(title: String, body: String) -> some View {
        Group {
            HStack(alignment: .center, spacing: 16) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(DS.ColorToken.primaryBlue.opacity(0.15))
                    .frame(width: 56, height: 56)
                    .overlay {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(DS.ColorToken.primaryBlue)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                    Text(body)
                        .font(.system(size: 13))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.ColorToken.primaryBlue.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

// MARK: - Month grid

private struct MonthCalendarWidget: View {
    let month: Date
    let selectedDay: Int
    let markedDays: Set<Int>
    var onDaySelected: (Int) -> Void

    private var cal: Calendar { AppCalendar.ru }

    private var monthTitle: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: month).capitalized
    }

    private var weekdaySymbols: [String] {
        ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]
    }

    private var gridDays: [Int?] {
        let c = cal
        guard let first = c.date(from: c.dateComponents([.year, .month], from: month)),
              let range = c.range(of: .day, in: .month, for: first)
        else { return [] }

        let weekday = c.component(.weekday, from: first)
        let offset = (weekday - c.firstWeekday + 7) % 7
        var cells: [Int?] = Array(repeating: nil, count: offset)
        for d in range {
            cells.append(d)
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(monthTitle)
                .font(.system(size: 18, weight: .medium))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 10) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, w in
                    Text(w)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .frame(maxWidth: .infinity)
                }

                ForEach(Array(gridDays.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Text(" ")
                            .frame(height: 36)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(16)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 3)
    }

    @ViewBuilder
    private func dayCell(_ day: Int) -> some View {
        let isSelected = day == selectedDay
        let hasMark = markedDays.contains(day)

        Button {
            onDaySelected(day)
        } label: {
            VStack(spacing: 4) {
                Text("\(day)")
                    .font(.system(size: 15, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Color.white : DS.ColorToken.textPrimary)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(isSelected ? DS.ColorToken.primaryBlue : Color.clear)
                    )

                if hasMark && !isSelected {
                    Capsule()
                        .fill(DS.ColorToken.primaryBlue)
                        .frame(width: 18, height: 3)
                } else {
                    Color.clear.frame(height: 3)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    CalendarDashboardView()
        .environmentObject(MainDashboardStore())
        .modelContainer(for: [QuickNote.self, CalendarTask.self], inMemory: true)
}
