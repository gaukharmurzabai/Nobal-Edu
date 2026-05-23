import Foundation

enum RoadmapStageMapper {
    static func map(
        templateTasks: [RoadmapTemplateTaskOut],
        studentTasks: [TaskOut]
    ) -> [RoadmapStageDisplay] {
        let sorted = templateTasks.sorted { $0.orderIndex < $1.orderIndex }
        var foundCurrent = false

        return sorted.map { template in
            let match = bestMatchingTask(templateTitle: template.title, tasks: studentTasks)
            let status = normalizedStatus(match?.status)

            let kind: RoadmapStageKind
            let badge: String
            let defaultSubtitle: String

            if status == "done" {
                kind = .completed
                badge = NavigatorCopy.badgeCompleted()
                defaultSubtitle = "Этап завершён."
            } else if status == "in_progress" {
                kind = .inProgress(percent: progressPercent(for: template.title, tasks: studentTasks), detail: match?.title ?? template.title)
                badge = NavigatorCopy.badgeInProgress()
                defaultSubtitle = "В работе."
                foundCurrent = true
            } else if !foundCurrent {
                kind = .inProgress(percent: 25, detail: "Текущий этап")
                badge = NavigatorCopy.badgeInProgress()
                defaultSubtitle = "Начните этот этап в задачах."
                foundCurrent = true
            } else if status == "review" || status == "pending" {
                kind = .review
                badge = NavigatorCopy.badgeInReview()
                defaultSubtitle = "Ожидаем обратную связь."
            } else {
                kind = .upcoming
                badge = NavigatorCopy.badgeUpcoming()
                defaultSubtitle = "Следующий этап."
            }

            return RoadmapStageDisplay(
                id: template.id,
                title: template.title,
                badge: badge,
                subtitle: template.description ?? defaultSubtitle,
                kind: kind
            )
        }
    }

    static func progressPercent(stages: [RoadmapStageDisplay]) -> Int {
        guard !stages.isEmpty else { return 0 }
        let completed = stages.filter {
            if case .completed = $0.kind { return true }
            return false
        }.count
        return min(100, max(0, completed * 100 / stages.count))
    }

    private static func bestMatchingTask(templateTitle: String, tasks: [TaskOut]) -> TaskOut? {
        let key = normalizedKey(templateTitle)
        guard !key.isEmpty else { return nil }

        let ranked = tasks.map { task -> (TaskOut, Int) in
            let title = normalizedKey(task.title)
            var score = 0
            if title == key { score += 20 }
            if title.contains(key) || key.contains(title) { score += 10 }
            if shareSignificantToken(templateTitle, task.title) { score += 6 }
            return (task, score)
        }
        .sorted { $0.1 > $1.1 }

        guard let best = ranked.first, best.1 >= 6 else { return nil }
        return best.0
    }

    private static func shareSignificantToken(_ a: String, _ b: String) -> Bool {
        let tokensA = Set(normalizedKey(a).split(separator: " ").filter { $0.count >= 4 })
        let tokensB = Set(normalizedKey(b).split(separator: " ").filter { $0.count >= 4 })
        return !tokensA.isDisjoint(with: tokensB)
    }

    private static func normalizedKey(_ text: String) -> String {
        text.lowercased()
            .replacingOccurrences(of: #"[^a-z0-9а-яё\s]"#, with: " ", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normalizedStatus(_ raw: String?) -> String {
        (raw ?? "").lowercased().replacingOccurrences(of: "-", with: "_")
    }

    private static func progressPercent(for templateTitle: String, tasks: [TaskOut]) -> Int {
        let related = tasks.filter {
            $0.title.localizedCaseInsensitiveContains(templateTitle.prefix(8))
                || templateTitle.localizedCaseInsensitiveContains($0.title.prefix(8))
        }
        guard !related.isEmpty else { return 45 }
        let done = related.filter { normalizedStatus($0.status) == "done" }.count
        return min(100, max(15, done * 100 / related.count))
    }
}
