import Foundation
import SwiftData
import SwiftUI

struct AdmissionProgressSnapshot: Equatable {
    let percent: Int
    let stepCurrent: Int
    let stepTotal: Int
    let semesterLabel: String
    let checklist: [AdmissionChecklistItem]
}

struct AdmissionChecklistItem: Equatable {
    let title: String
    let isDone: Bool
}

@MainActor
final class MainDashboardStore: ObservableObject {
    @Published private(set) var profile: MainUserProfile?
    @Published private(set) var alumniStories: [MainAlumniStory] = []
    @Published private(set) var faqItems: [MainFAQItem] = []
    @Published private(set) var universities: [MainUniversityItem] = []
    @Published private(set) var calendarEvents: [MainCalendarEvent] = []
    @Published private(set) var studentTasks: [TaskOut] = []
    @Published private(set) var lastConductorMessage: String?
    @Published private(set) var lastConductorMessageAt: Date?
    @Published private(set) var admissionProgress: AdmissionProgressSnapshot?
    @Published private(set) var unreadNotificationsCount: Int = 0
    @Published private(set) var dashboardSnapshot: StudentDashboardSnapshot?
    @Published private(set) var prepTipFromServer: (title: String, body: String)?
    @Published private(set) var isLoading: Bool = false
    /// Профиль бар кезде фондық refresh (бөлімдер бөлек loading көрсетеді).
    @Published private(set) var isRefreshing: Bool = false
    @Published private(set) var hasCompletedInitialLoad = false
    @Published private(set) var lastErrorMessage: String?

    private let api: MainDashboardAPI
    private let tasksAPI: TasksAPI
    private let messagesAPI: MessagesAPI
    private let notificationsAPI: NotificationsAPI
    private let calendarAPI: CalendarAPI
    private let roadmapsAPI: RoadmapsAPI
    private let profileAPI: ProfileAPI
    private let studentDashboardAPI: StudentDashboardAPI
    private let calendar: Calendar
    private var offlineContext: ModelContext?

    init(
        api: MainDashboardAPI = MainDashboardAPI(),
        tasksAPI: TasksAPI = TasksAPI(),
        messagesAPI: MessagesAPI = MessagesAPI(),
        notificationsAPI: NotificationsAPI = NotificationsAPI(),
        calendarAPI: CalendarAPI = CalendarAPI(),
        roadmapsAPI: RoadmapsAPI = RoadmapsAPI(),
        profileAPI: ProfileAPI = ProfileAPI(),
        studentDashboardAPI: StudentDashboardAPI = StudentDashboardAPI()
    ) {
        self.api = api
        self.tasksAPI = tasksAPI
        self.messagesAPI = messagesAPI
        self.notificationsAPI = notificationsAPI
        self.calendarAPI = calendarAPI
        self.roadmapsAPI = roadmapsAPI
        self.profileAPI = profileAPI
        self.studentDashboardAPI = studentDashboardAPI
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "ru_RU")
        c.firstWeekday = 2
        c.timeZone = .current
        self.calendar = c
    }

    func attachOfflinePersistence(_ context: ModelContext) {
        offlineContext = context
        if admissionProgress == nil,
           let cached = LocalContentStore.loadCachedAdmissionProgress(context: context) {
            admissionProgress = cached
        }
    }

    func refreshIfPossible(auth: AuthStore) async {
        guard auth.state == .authenticated, let token = auth.tokens?.accessToken else {
            clear()
            return
        }

        let showBlockingLoad = profile == nil
        if showBlockingLoad {
            isLoading = true
        } else {
            isRefreshing = true
        }
        lastErrorMessage = nil
        defer {
            isLoading = false
            isRefreshing = false
        }

        let interval = Self.currentMonthPlusThreeMonthsWindow(reference: Date(), calendar: calendar)

        let userId = auth.currentUserId

        if AppConfig.isAPIBaseURLPlaceholder {
            lastErrorMessage = "API_BASE_URL не настроен."
            return
        }

        var sectionErrors: [String] = []

        do {
            profile = try await api.fetchCurrentUser(accessToken: token)
        } catch {
            if let offlineContext,
               admissionProgress == nil,
               let cached = LocalContentStore.loadCachedAdmissionProgress(context: offlineContext) {
                admissionProgress = cached
            }
            lastErrorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить профиль."
            return
        }

        async let alumniTask = api.listAlumni(accessToken: token)
        async let faqsTask = api.listFAQs(accessToken: token)
        async let uniTask = api.listUniversities(accessToken: token, page: 1, pageSize: 8)
        async let eventsTask = api.listCalendarEvents(accessToken: token, from: interval.start, to: interval.end)
        async let tasksTask = loadStudentTasks(token: token, userId: userId)
        async let lastMsgTask = fetchLastConductorMessage(token: token, userId: userId)
        async let unreadTask = fetchUnreadCount(token: token)
        async let dashboardTask = fetchDashboardSnapshot(token: token, userId: userId)

        do {
            alumniStories = try await alumniTask
        } catch {
            sectionErrors.append(Self.sectionErrorLabel("истории поступления", error: error))
        }

        do {
            faqItems = try await faqsTask
        } catch {
            sectionErrors.append(Self.sectionErrorLabel("Вопросы", error: error))
        }

        do {
            universities = try await uniTask
        } catch {
            sectionErrors.append(Self.sectionErrorLabel("университеты", error: error))
        }

        do {
            calendarEvents = try await eventsTask
        } catch {
            sectionErrors.append(Self.sectionErrorLabel("календарь", error: error))
        }

        var loadedTasks: [TaskOut] = []
        do {
            loadedTasks = try await tasksTask
            studentTasks = loadedTasks
        } catch {
            sectionErrors.append(Self.sectionErrorLabel("задачи", error: error))
        }

        let messagePreview = await lastMsgTask
        lastConductorMessage = messagePreview.text
        lastConductorMessageAt = messagePreview.date
        unreadNotificationsCount = await unreadTask

        if let snap = await dashboardTask {
            dashboardSnapshot = snap
            if let title = snap.prepTipTitle, let body = snap.prepTipBody, !title.isEmpty {
                prepTipFromServer = (title, body)
            } else {
                prepTipFromServer = nil
            }
        }

        let computed = await computeAdmissionProgress(
            token: token,
            userId: userId,
            tasks: loadedTasks
        )
        admissionProgress = computed
        if let computed, let offlineContext {
            LocalContentStore.saveAdmissionProgress(computed, context: offlineContext)
        }

        if !sectionErrors.isEmpty {
            lastErrorMessage = "Часть данных не загрузилась: " + sectionErrors.joined(separator: "; ")
        }

        hasCompletedInitialLoad = true
    }

    private static func sectionErrorLabel(_ section: String, error: Error) -> String {
        let detail = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        return "\(section) (\(detail))"
    }

    func markedDaysContainingEvents(in month: Date) -> Set<Int> {
        let ym = calendar.dateComponents([.year, .month], from: month)
        var out: Set<Int> = []
        for ev in calendarEvents {
            guard let date = CalendarEventDateParser.parse(ev.startTime) else { continue }
            let c = calendar.dateComponents([.year, .month, .day], from: date)
            guard c.year == ym.year, c.month == ym.month, let day = c.day else { continue }
            out.insert(day)
        }
        return out
    }

    func tasks(on day: Date) -> [TaskOut] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return studentTasks.filter { task in
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw) else { return false }
            return date >= start && date < end
        }
    }

    func markedDaysContainingTasksOrEvents(in month: Date) -> Set<Int> {
        var days = markedDaysContainingEvents(in: month)
        let ym = calendar.dateComponents([.year, .month], from: month)
        for task in studentTasks {
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw) else { continue }
            let c = calendar.dateComponents([.year, .month, .day], from: date)
            guard c.year == ym.year, c.month == ym.month, let day = c.day else { continue }
            days.insert(day)
        }
        return days
    }

    func events(on day: Date) -> [MainCalendarEvent] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return calendarEvents.filter { ev in
            guard let date = CalendarEventDateParser.parse(ev.startTime) else { return false }
            return date >= start && date < end
        }
        .sorted { a, b in
            let da = CalendarEventDateParser.parse(a.startTime) ?? .distantPast
            let db = CalendarEventDateParser.parse(b.startTime) ?? .distantPast
            return da < db
        }
    }

    func displayGreetingName() -> String? {
        let raw = profile?.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let raw, !raw.isEmpty else { return nil }
        let parts = raw.split(separator: " ").map(String.init)
        return parts.first
    }

    // MARK: - Calendar dashboard helpers

    struct UrgentItem: Identifiable {
        let id: String
        let label: String
        let title: String
        let isDeadline: Bool
    }

    struct ReminderItem: Identifiable {
        let id: String
        let icon: String
        let iconTint: String
        let title: String
        let subtitle: String
        let action: String
        let isTask: Bool
        let scheduleDate: Date?
    }

    struct DeadlineCardItem: Identifiable {
        let id: String
        let badge: String
        let title: String
        let subtitle: String
        let checks: [(String, Bool)]
        var progressFraction: Double {
            guard !checks.isEmpty else { return 0 }
            let done = checks.filter(\.1).count
            return Double(done) / Double(checks.count)
        }
    }

    var urgentTodayProgress: (completed: Int, total: Int) {
        if let snap = dashboardSnapshot,
           let total = snap.urgentTotal, total > 0,
           let completed = snap.urgentCompleted {
            return (min(completed, total), total)
        }
        let today = todayUrgentEntries()
        let total = max(today.count, today.isEmpty ? 0 : today.count)
        guard total > 0 else { return (0, 0) }
        let done = today.filter(\.isDone).count
        return (done, total)
    }

    var urgentTodayItems: [UrgentItem] {
        let start = calendar.startOfDay(for: Date())
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }

        var items: [UrgentItem] = []

        for task in studentTasks {
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw),
                  date >= start, date < end else { continue }
            items.append(UrgentItem(
                id: "task-\(task.id)",
                label: "ЗАДАЧА",
                title: task.title,
                isDeadline: false
            ))
        }

        for ev in calendarEvents {
            guard let date = CalendarEventDateParser.parse(ev.startTime),
                  date >= start, date < end else { continue }
            items.append(UrgentItem(
                id: "ev-\(ev.id)",
                label: "ДЕДЛАЙН",
                title: ev.title,
                isDeadline: true
            ))
        }

        return Array(items.prefix(6))
    }

    var reminderItems: [ReminderItem] {
        let now = Date()
        guard let horizon = calendar.date(byAdding: .day, value: 7, to: now) else { return [] }

        var items: [ReminderItem] = []

        for task in studentTasks where task.status != "done" {
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw),
                  date >= now, date <= horizon else { continue }
            items.append(ReminderItem(
                id: task.id,
                icon: "alarm.fill",
                iconTint: "red",
                title: task.title,
                subtitle: relativeDeadlineSubtitle(to: date),
                action: CalendarCopy.reminderOk,
                isTask: true,
                scheduleDate: date
            ))
        }

        for ev in calendarEvents {
            guard let date = CalendarEventDateParser.parse(ev.startTime),
                  date >= now, date <= horizon else { continue }
            items.append(ReminderItem(
                id: ev.id,
                icon: "calendar",
                iconTint: "orange",
                title: ev.title,
                subtitle: formattedReminderDate(date),
                action: CalendarCopy.reminderDetails,
                isTask: false,
                scheduleDate: date
            ))
        }

        return Array(items.sorted { lhs, rhs in
            lhs.subtitle < rhs.subtitle
        }.prefix(5))
    }

    var upcomingDeadlineCards: [DeadlineCardItem] {
        let now = Date()
        var byDay: [Date: [(Date, String, String, String, Bool)]] = [:]

        for task in studentTasks {
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw),
                  date >= now else { continue }
            let day = calendar.startOfDay(for: date)
            let done = task.status == "done"
            byDay[day, default: []].append((date, task.id, task.title, "Личная задача", done))
        }

        for ev in calendarEvents {
            guard let date = CalendarEventDateParser.parse(ev.startTime),
                  date >= now else { continue }
            let day = calendar.startOfDay(for: date)
            let subtitle = ev.description ?? ev.eventType
            byDay[day, default: []].append((date, ev.id, ev.title, subtitle, false))
        }

        return byDay.keys.sorted().prefix(8).compactMap { day -> DeadlineCardItem? in
            guard let entries = byDay[day]?.sorted(by: { $0.0 < $1.0 }), let first = entries.first else {
                return nil
            }
            let checks = entries.map { ($0.2, $0.4) }
            let title = entries.count > 1 ? deadlineGroupTitle(from: entries.map(\.2)) : first.2
            let subtitle = entries.count > 1 ? "\(entries.count) пунктов" : first.3
            return DeadlineCardItem(
                id: "group-\(day.timeIntervalSince1970)",
                badge: daysRemainingLabel(to: first.0),
                title: title,
                subtitle: subtitle,
                checks: checks
            )
        }
    }

    var monthlyOverviewStats: (studyHours: Int, tasksDone: Int, exams: Int) {
        if let snap = dashboardSnapshot {
            let hours = snap.studyHours ?? computedMonthlyStats().studyHours
            let tasks = snap.tasksDone ?? computedMonthlyStats().tasksDone
            let exams = snap.examsCount ?? computedMonthlyStats().exams
            return (hours, tasks, exams)
        }
        return computedMonthlyStats()
    }

    func completeReminderTask(auth: AuthStore, taskId: String) async {
        _ = await updateTaskStatus(auth: auth, taskId: taskId, status: "done")
    }

    private func computedMonthlyStats() -> (studyHours: Int, tasksDone: Int, exams: Int) {
        let now = Date()
        let ym = calendar.dateComponents([.year, .month], from: now)
        let tasksDone = studentTasks.filter { task in
            guard task.status == "done" else { return false }
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw) else { return true }
            let c = calendar.dateComponents([.year, .month], from: date)
            return c.year == ym.year && c.month == ym.month
        }.count

        let exams = calendarEvents.filter { ev in
            guard let date = CalendarEventDateParser.parse(ev.startTime) else { return false }
            let c = calendar.dateComponents([.year, .month], from: date)
            guard c.year == ym.year, c.month == ym.month else { return false }
            let t = ev.eventType.lowercased()
            return t.contains("exam") || t.contains("test") || t.contains("экзам")
        }.count

        let studyHours = min(99, tasksDone * 2 + exams * 4 + calendarEvents.count)
        return (studyHours, tasksDone, exams)
    }

    private struct TodayUrgentEntry {
        let isDone: Bool
    }

    private func todayUrgentEntries() -> [TodayUrgentEntry] {
        let start = calendar.startOfDay(for: Date())
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }

        var entries: [TodayUrgentEntry] = []
        for task in studentTasks {
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw),
                  date >= start, date < end else { continue }
            entries.append(TodayUrgentEntry(isDone: task.status == "done"))
        }
        for ev in calendarEvents {
            guard let date = CalendarEventDateParser.parse(ev.startTime),
                  date >= start, date < end else { continue }
            entries.append(TodayUrgentEntry(isDone: date < Date()))
        }
        return entries
    }

    private func deadlineGroupTitle(from titles: [String]) -> String {
        if let first = titles.first {
            let words = first.split(separator: " ")
            if words.count >= 2 {
                return "\(words[0]) \(words[1])"
            }
            return first
        }
        return "Дедлайн"
    }

    private func daysRemainingLabel(to date: Date) -> String {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: date)).day ?? 0
        if days <= 0 { return "Сегодня" }
        if days == 1 { return "1 день осталось" }
        return "\(days) дней осталось"
    }

    private func relativeDeadlineSubtitle(to date: Date) -> String {
        "Дедлайн: \(formattedReminderDate(date))"
    }

    private func formattedReminderDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateStyle = .short
        f.timeStyle = .short
        return f.string(from: date)
    }

    private func shortDayLabel(for date: Date) -> String {
        if calendar.isDateInTomorrow(date) { return "Завтра" }
        if calendar.isDateInToday(date) { return "Сегодня" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM"
        return f.string(from: date)
    }

    func updateTaskStatus(auth: AuthStore, taskId: String, status: String) async -> Bool {
        guard let token = auth.tokens?.accessToken else { return false }
        do {
            _ = try await tasksAPI.updateStatus(accessToken: token, taskId: taskId, status: status)
            await refreshIfPossible(auth: auth)
            return true
        } catch {
            lastErrorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось обновить задачу."
            return false
        }
    }

    func createPersonalTask(
        auth: AuthStore,
        title: String,
        description: String?,
        deadline: Date,
        priority: String? = nil,
        reminderEnabled: Bool? = nil,
        reminderMinutesBefore: Int? = nil,
        location: String? = nil,
        taskType: String? = nil
    ) async throws {
        guard let token = auth.tokens?.accessToken else {
            throw APIError.server(statusCode: 401, payload: nil, body: nil)
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        _ = try await tasksAPI.createPersonal(
            accessToken: token,
            body: TaskCreateBody(
                title: title,
                description: description,
                deadline: iso.string(from: deadline),
                priority: priority,
                reminderEnabled: reminderEnabled,
                reminderMinutesBefore: reminderMinutesBefore,
                location: location,
                taskType: taskType
            )
        )
    }

    func createCalendarEvent(
        auth: AuthStore,
        title: String,
        description: String?,
        eventType: String,
        start: Date,
        end: Date
    ) async throws {
        guard let token = auth.tokens?.accessToken else {
            throw APIError.server(statusCode: 401, payload: nil, body: nil)
        }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        _ = try await calendarAPI.create(
            accessToken: token,
            body: CalendarEventCreateBody(
                title: title,
                description: description,
                eventType: eventType,
                startTime: iso.string(from: start),
                endTime: iso.string(from: end),
                allDay: false,
                color: "blue"
            )
        )
    }

    private func clear() {
        profile = nil
        alumniStories = []
        faqItems = []
        universities = []
        calendarEvents = []
        studentTasks = []
        lastConductorMessage = nil
        lastConductorMessageAt = nil
        admissionProgress = nil
        unreadNotificationsCount = 0
        dashboardSnapshot = nil
        prepTipFromServer = nil
        lastErrorMessage = nil
        hasCompletedInitialLoad = false
    }

    private func fetchDashboardSnapshot(token: String, userId: String?) async -> StudentDashboardSnapshot? {
        guard let userId else { return nil }
        return try? await studentDashboardAPI.fetch(accessToken: token, studentId: userId)
    }

    func relativeTimeSinceLastConductorMessage() -> String? {
        guard let date = lastConductorMessageAt else { return nil }
        return RelativeDateTimeFormatter().localizedString(for: date, relativeTo: Date())
    }

    private func loadStudentTasks(token: String, userId: String?) async throws -> [TaskOut] {
        guard let userId else { return [] }
        var page = 1
        var all: [TaskOut] = []
        repeat {
            let resp = try await tasksAPI.listStudentTasks(
                accessToken: token,
                studentId: userId,
                page: page,
                pageSize: 50
            )
            all.append(contentsOf: resp.data)
            guard let meta = resp.meta else { break }
            if page * meta.pageSize >= meta.total || resp.data.isEmpty { break }
            page += 1
        } while page <= 20
        return all
    }

    private func fetchUnreadCount(token: String) async -> Int {
        (try? await notificationsAPI.unreadCount(accessToken: token)) ?? 0
    }

    private struct ConductorMessagePreview {
        let text: String?
        let date: Date?
    }

    private func fetchLastConductorMessage(token: String, userId: String?) async -> ConductorMessagePreview {
        guard let userId else { return .init(text: nil, date: nil) }
        guard let convo = try? await messagesAPI.myConversation(accessToken: token).data else {
            return .init(text: nil, date: nil)
        }
        guard let list = try? await messagesAPI.listMessages(
            accessToken: token,
            conversationId: convo.id,
            limit: 30,
            offset: 0
        ) else { return .init(text: nil, date: nil) }
        guard let msg = list.data.last(where: { $0.senderId != userId }) else {
            return .init(text: nil, date: nil)
        }
        let date = msg.createdAt.flatMap(CalendarEventDateParser.parse)
        return .init(text: msg.body, date: date)
    }

    private func computeAdmissionProgress(
        token: String,
        userId: String?,
        tasks: [TaskOut]
    ) async -> AdmissionProgressSnapshot? {
        guard let userId else { return nil }

        let profile = try? await profileAPI.fetchStudentProfile(accessToken: token, studentId: userId)
        let semesterLabel = AdmissionProgressCalculator.semesterLabel(from: profile?.notes)

        var templateTasks: [RoadmapTemplateTaskOut] = []
        if let roadmaps = try? await roadmapsAPI.studentRoadmaps(accessToken: token, studentId: userId),
           let active = roadmaps.first(where: { $0.isActive }) ?? roadmaps.first,
           let roadmapId = active.roadmapId,
           let detail = try? await roadmapsAPI.detail(accessToken: token, roadmapId: roadmapId).data {
            templateTasks = detail.templateTasks
        }

        return AdmissionProgressCalculator.build(
            tasks: tasks,
            templateTasks: templateTasks,
            semesterLabel: semesterLabel
        )
    }

    private static func currentMonthPlusThreeMonthsWindow(reference: Date, calendar: Calendar) -> (start: Date, end: Date) {
        let comp = calendar.dateComponents([.year, .month], from: reference)
        let start = calendar.date(from: comp) ?? reference
        let end = calendar.date(byAdding: .month, value: 3, to: start) ?? reference
        return (start, end)
    }

}
