import SwiftData
import SwiftUI

/// Расписание выбранного дня (sheet с макета).
struct CalendarDayScheduleView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @Query(sort: \CalendarTask.startTime) private var localTasks: [CalendarTask]

    let date: Date

    @State private var togglingTaskId: String?
    @State private var showCreateTask = false

    private var apiEvents: [MainCalendarEvent] {
        mainDashboard.events(on: date)
    }

    private var apiTasks: [TaskOut] {
        mainDashboard.tasks(on: date)
    }

    private var tasksForDay: [CalendarTask] {
        localTasks.filter { AppCalendar.isSameDay($0.scheduledDay, date) }
    }

    private var totalCount: Int {
        apiEvents.count + apiTasks.count + tasksForDay.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                sheetGrabber
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .padding(.bottom, 18)

                header
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)

                if rows.isEmpty {
                    emptyState
                        .padding(.horizontal, 20)
                        .padding(.bottom, 32)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                            CalendarDayEventRow(row: row)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    toggleCompletion(for: row)
                                }
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)

                            if index < rows.count - 1 {
                                Divider()
                                    .padding(.leading, 88)
                            }
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.surface)
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 12) {
                NavGlassCloseButton()

                Button { showCreateTask = true } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(DS.ColorToken.primaryBlue)
                        .clipShape(Circle())
                        .shadow(color: DS.ColorToken.primaryBlue.opacity(0.35), radius: 10, x: 0, y: 4)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 12)
            .padding(.trailing, 20)
        }
        .sheet(isPresented: $showCreateTask) {
            CreateCalendarTaskView(date: date)
                .environmentObject(auth)
                .environmentObject(mainDashboard)
        }
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(28)
    }

    private var sheetGrabber: some View {
        Capsule()
            .fill(Color.black.opacity(0.12))
            .frame(width: 40, height: 5)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(CalendarFormatters.dayTitle.string(from: date))
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            Text(eventsSubtitle)
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.trailing, 64)
    }

    private var eventsSubtitle: String {
        let n = totalCount
        switch n {
        case 0: return "Нет событий"
        case 1: return "1 событие запланировано"
        case 2...4: return "\(n) события запланировано"
        default: return "\(n) событий запланировано"
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("На этот день пока ничего нет")
                .font(.system(size: 16, weight: .medium))
            Text("Нажмите +, чтобы создать задание или дедлайн.")
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 20)
    }

    private var rows: [CalendarDayEventRow.Model] {
        var out: [CalendarDayEventRow.Model] = []
        out.append(contentsOf: apiEvents.map { CalendarDayEventRow.Model(apiEvent: $0) })
        out.append(contentsOf: apiTasks.map { CalendarDayEventRow.Model(apiTask: $0) })
        out.append(contentsOf: tasksForDay.map { CalendarDayEventRow.Model(localTask: $0) })
        return out.sorted { $0.sortDate < $1.sortDate }
    }

    private func toggleCompletion(for row: CalendarDayEventRow.Model) {
        guard row.id.hasPrefix("task-"), !row.isCompleted else { return }
        let taskId = String(row.id.dropFirst("task-".count))
        guard togglingTaskId == nil else { return }
        togglingTaskId = taskId
        Task {
            _ = await mainDashboard.updateTaskStatus(auth: auth, taskId: taskId, status: "done")
            togglingTaskId = nil
        }
    }
}

// MARK: - Row

struct CalendarDayEventRow: View {
    struct Model: Identifiable {
        let id: String
        let timeText: String
        let icon: String
        let accent: RowAccent
        let title: String
        let tags: [Tag]
        let isCompleted: Bool
        let sortDate: Date

        struct Tag: Identifiable {
            let id: String
            let text: String
            let style: RowAccent
        }

        init(apiEvent: MainCalendarEvent) {
            let start = CalendarEventDateParser.parse(apiEvent.startTime) ?? .now
            id = "api-\(apiEvent.id)"
            sortDate = start
            timeText = CalendarFormatters.time.string(from: start)
            let accent = RowAccent(apiEventType: apiEvent.eventType)
            self.accent = accent
            icon = accent.icon
            title = apiEvent.title
            isCompleted = false
            tags = [
                Tag(id: "type", text: accent.primaryTag, style: accent),
                Tag(id: "status", text: "TODO", style: accent),
            ]
        }

        init(apiTask: TaskOut) {
            let start = apiTask.dueDate.flatMap(CalendarEventDateParser.parse) ?? .now
            id = "task-\(apiTask.id)"
            sortDate = start
            timeText = CalendarFormatters.time.string(from: start)
            accent = .task
            icon = "checklist"
            title = apiTask.title
            isCompleted = apiTask.status == "done"
            let status = (apiTask.status ?? "todo").uppercased()
            tags = [
                Tag(id: "type", text: "TASK", style: .task),
                Tag(id: "status", text: status, style: .task),
            ]
        }

        init(localTask: CalendarTask) {
            id = "local-\(String(describing: localTask.persistentModelID))"
            sortDate = localTask.startTime
            timeText = CalendarFormatters.time.string(from: localTask.startTime)
            accent = localTask.kind == .deadline ? .deadline : .task
            icon = localTask.kind.icon
            title = localTask.title
            isCompleted = localTask.isCompleted
            let status = localTask.isCompleted ? "DONE" : "TODO"
            tags = [
                Tag(id: "type", text: accent.primaryTag, style: accent),
                Tag(id: "status", text: status, style: accent),
            ]
        }
    }

    enum RowAccent {
        case deadline
        case task
        case meeting

        var primaryTag: String {
            switch self {
            case .deadline: "DEADLINE"
            case .task: "TASK"
            case .meeting: "MEETING"
            }
        }

        var icon: String {
            switch self {
            case .deadline: "flag.fill"
            case .task: "doc.text.fill"
            case .meeting: "person.2.fill"
            }
        }

        var timeBackground: Color {
            switch self {
            case .deadline: Color.red.opacity(0.12)
            case .task: DS.ColorToken.primaryBlue.opacity(0.12)
            case .meeting: Color.green.opacity(0.12)
            }
        }

        var timeForeground: Color {
            switch self {
            case .deadline: Color.red.opacity(0.9)
            case .task: DS.ColorToken.primaryBlue
            case .meeting: Color.green.opacity(0.85)
            }
        }

        var tagBackground: Color {
            switch self {
            case .deadline: Color.red.opacity(0.12)
            case .task: DS.ColorToken.primaryBlue.opacity(0.12)
            case .meeting: Color.green.opacity(0.12)
            }
        }

        var tagForeground: Color {
            switch self {
            case .deadline: Color.red.opacity(0.9)
            case .task: DS.ColorToken.primaryBlue
            case .meeting: Color.green.opacity(0.85)
            }
        }

        init(apiEventType: String) {
            let t = apiEventType.lowercased()
            if t.contains("deadline") || t.contains("due") {
                self = .deadline
            } else if t.contains("meeting") || t.contains("call") {
                self = .meeting
            } else {
                self = .task
            }
        }
    }

    let row: Model

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(spacing: 6) {
                Text(row.timeText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(row.accent.timeForeground)
                Image(systemName: row.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(row.accent.timeForeground)
            }
            .frame(width: 58, height: 58)
            .background(row.accent.timeBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text(row.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(row.isCompleted ? DS.ColorToken.textSecondary : DS.ColorToken.textPrimary)
                    .strikethrough(row.isCompleted, color: DS.ColorToken.textSecondary)

                HStack(spacing: 8) {
                    ForEach(row.tags) { tag in
                        Text(tag.text)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(tag.style.tagForeground)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(tag.style.tagBackground)
                            .clipShape(Capsule())
                    }
                }
            }

            Spacer(minLength: 4)

            if row.isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(Color.green.opacity(0.85))
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.5))
            }
        }
    }
}

#Preview {
    CalendarDayScheduleView(date: .now)
        .environmentObject(MainDashboardStore())
        .modelContainer(for: [QuickNote.self, CalendarTask.self], inMemory: true)
}
