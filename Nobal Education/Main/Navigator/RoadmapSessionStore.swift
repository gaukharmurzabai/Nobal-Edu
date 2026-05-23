import Foundation

enum RoadmapStageKind {
    case completed
    case review
    case inProgress(percent: Int, detail: String)
    case upcoming
}

struct RoadmapStageDisplay: Identifiable {
    let id: String
    let title: String
    let badge: String
    let subtitle: String
    let kind: RoadmapStageKind
}

struct RoadmapUrgentDisplay {
    let title: String
    let daysLabel: String
    let subtitle: String
}

@MainActor
final class RoadmapSessionStore: ObservableObject {
    @Published private(set) var progressPercent = 0
    @Published private(set) var stages: [RoadmapStageDisplay] = []
    @Published private(set) var urgent: RoadmapUrgentDisplay?
    @Published private(set) var subtitle = ""
    @Published private(set) var roadmapTitle: String?
    @Published private(set) var isLoading = false
    @Published private(set) var isAssigning = false
    @Published private(set) var loadError: String?
    @Published private(set) var emptyMessage: String?

    private let roadmapsAPI = RoadmapsAPI()
    private let tasksAPI = TasksAPI()

    var hasRoadmapContent: Bool { !stages.isEmpty }
    var needsAssignment: Bool { emptyMessage != nil && loadError == nil && !hasRoadmapContent }

    func load(auth: AuthStore, university: UniversityCatalogItem, autoAssignIfMissing: Bool = true) async {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else {
            applyEmpty(university: university, tasks: [], error: "Войдите в аккаунт, чтобы открыть роудмап.")
            return
        }

        if AppConfig.isAPIBaseURLPlaceholder {
            applyEmpty(university: university, tasks: [], error: "API_BASE_URL не настроен. Укажите URL сервера в Info.plist.")
            return
        }

        isLoading = true
        loadError = nil
        emptyMessage = nil
        defer { isLoading = false }

        let major = await loadTargetMajor(token: token, studentId: studentId)
        let majorLabel = major ?? "Компьютерные науки"

        do {
            let roadmapId = try await resolveRoadmapId(
                token: token,
                studentId: studentId,
                university: university,
                autoAssign: autoAssignIfMissing
            )

            async let detailTask = roadmapsAPI.detail(accessToken: token, roadmapId: roadmapId)
            async let tasksTask = tasksAPI.listStudentTasks(
                accessToken: token,
                studentId: studentId,
                page: 1,
                pageSize: 100
            )

            let wire = try await detailTask
            let tasks = (try await tasksTask).data

            guard let detail = wire.data else {
                applyEmpty(university: university, tasks: tasks, empty: NavigatorCopy.roadmapNoStagesSubtitle)
                return
            }

            let templateTasks = detail.templateTasks.sorted { $0.orderIndex < $1.orderIndex }
            if templateTasks.isEmpty, autoAssignIfMissing {
                _ = try? await RoadmapAssignHelper.assign(
                    accessToken: token,
                    studentId: studentId,
                    university: university,
                    api: roadmapsAPI
                )
                let reassignedRoadmapId = try await RoadmapAssignHelper.resolveActiveRoadmapId(
                    accessToken: token,
                    studentId: studentId,
                    university: university,
                    api: roadmapsAPI
                )
                let retry = try await roadmapsAPI.detail(accessToken: token, roadmapId: reassignedRoadmapId)
                guard let retryDetail = retry.data else {
                    applyEmpty(university: university, tasks: tasks, empty: NavigatorCopy.roadmapNoStagesSubtitle)
                    return
                }
                applyLoaded(
                    university: university,
                    majorLabel: majorLabel,
                    detail: retryDetail,
                    tasks: tasks
                )
                return
            }

            if templateTasks.isEmpty {
                applyEmpty(university: university, tasks: tasks, empty: NavigatorCopy.roadmapNoStagesSubtitle)
                return
            }

            applyLoaded(university: university, majorLabel: majorLabel, detail: detail, tasks: tasks)
        } catch {
            applyEmpty(
                university: university,
                tasks: [],
                error: (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить роудмап."
            )
        }
    }

    /// Кнопка «Назначить роудмап» на пустом экране.
    func ensureAssignedAndReload(auth: AuthStore, university: UniversityCatalogItem) async {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else { return }

        isAssigning = true
        defer { isAssigning = false }

        do {
            _ = try await RoadmapAssignHelper.assign(
                accessToken: token,
                studentId: studentId,
                university: university,
                api: roadmapsAPI
            )
            await load(auth: auth, university: university, autoAssignIfMissing: false)
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? "Не удалось назначить роудмап."
            emptyMessage = nil
        }
    }

    private func resolveRoadmapId(
        token: String,
        studentId: String,
        university: UniversityCatalogItem,
        autoAssign: Bool
    ) async throws -> String {
        let existing = try await roadmapsAPI.studentRoadmaps(accessToken: token, studentId: studentId)
        if let active = existing.first(where: { $0.isActive }),
           let id = active.roadmapId, !id.isEmpty {
            return id
        }
        if let any = existing.compactMap(\.roadmapId).first(where: { !$0.isEmpty }) {
            return any
        }
        guard autoAssign else {
            throw RoadmapAssignError.noTemplates
        }
        return try await RoadmapAssignHelper.resolveActiveRoadmapId(
            accessToken: token,
            studentId: studentId,
            university: university,
            api: roadmapsAPI
        )
    }

    private func applyLoaded(
        university: UniversityCatalogItem,
        majorLabel: String,
        detail: RoadmapDetailWire.Detail,
        tasks: [TaskOut]
    ) {
        roadmapTitle = detail.roadmap.title
        subtitle = "\(majorLabel) @ \(shortName(university.name))"
        stages = RoadmapStageMapper.map(templateTasks: detail.templateTasks, studentTasks: tasks)
        progressPercent = RoadmapStageMapper.progressPercent(stages: stages)
        urgent = pickUrgent(from: tasks, universityName: university.name)
        loadError = nil
        emptyMessage = nil
    }

    private func loadTargetMajor(token: String, studentId: String) async -> String? {
        let profileAPI = ProfileAPI()
        guard let profile = try? await profileAPI.fetchStudentProfile(accessToken: token, studentId: studentId),
              let major = profile.targetMajor, !major.isEmpty else { return nil }
        return major
    }

    private func pickUrgent(from tasks: [TaskOut], universityName: String) -> RoadmapUrgentDisplay? {
        let cal = AppCalendar.ru
        let now = Date()
        guard let limit = cal.date(byAdding: .day, value: 14, to: now) else { return nil }

        let urgentTasks = tasks.compactMap { task -> (TaskOut, Date)? in
            guard let raw = task.dueDate,
                  let date = CalendarEventDateParser.parse(raw),
                  date >= now, date <= limit else { return nil }
            let status = (task.status ?? "").lowercased()
            guard status != "done" else { return nil }
            return (task, date)
        }
        .sorted { $0.1 < $1.1 }

        guard let first = urgentTasks.first else { return nil }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: now), to: cal.startOfDay(for: first.1)).day ?? 0
        let label = days <= 0 ? "Сегодня!" : days == 1 ? "1 день!" : "\(days) дн."
        return RoadmapUrgentDisplay(
            title: first.0.title,
            daysLabel: label,
            subtitle: "Дедлайн для \(universityName)."
        )
    }

    private func applyEmpty(university: UniversityCatalogItem, tasks: [TaskOut], error: String? = nil, empty: String? = nil) {
        stages = []
        progressPercent = 0
        roadmapTitle = nil
        urgent = pickUrgent(from: tasks, universityName: university.name)
        loadError = error
        emptyMessage = empty
        if subtitle.isEmpty {
            subtitle = "Компьютерные науки · \(shortName(university.name))"
        }
    }

    private func shortName(_ name: String) -> String {
        name.replacingOccurrences(of: " University", with: "")
            .components(separatedBy: " ").first ?? name
    }
}
   
