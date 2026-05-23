import Foundation

/// Есептеу `RoadmapStageMapper` арқылы — Home «Прогресс поступления» = Navigator «Прогресс пути».
enum AdmissionProgressCalculator {
    static func build(
        tasks: [TaskOut],
        templateTasks: [RoadmapTemplateTaskOut],
        semesterLabel: String
    ) -> AdmissionProgressSnapshot {
        guard !templateTasks.isEmpty else {
            return AdmissionProgressSnapshot(
                percent: 0,
                stepCurrent: 1,
                stepTotal: 1,
                semesterLabel: semesterLabel,
                checklist: [
                    AdmissionChecklistItem(title: "Выберите университет в разделе «ВУЗы»", isDone: false),
                    AdmissionChecklistItem(title: "Откройте персональный роудмап", isDone: false),
                ]
            )
        }

        let stages = RoadmapStageMapper.map(templateTasks: templateTasks, studentTasks: tasks)
        let total = max(stages.count, 1)
        let percent = RoadmapStageMapper.progressPercent(stages: stages)
        let completedCount = stages.filter {
            if case .completed = $0.kind { return true }
            return false
        }.count
        let stepCurrent: Int
        if percent >= 100 {
            stepCurrent = total
        } else {
            stepCurrent = min(total, max(1, completedCount + 1))
        }

        var checklist: [AdmissionChecklistItem] = []
        if let lastDone = stages.last(where: {
            if case .completed = $0.kind { return true }
            return false
        }) {
            checklist.append(AdmissionChecklistItem(title: lastDone.title, isDone: true))
        }
        if let current = stages.first(where: {
            switch $0.kind {
            case .inProgress, .review: return true
            default: return false
            }
        }) ?? stages.first(where: {
            if case .upcoming = $0.kind { return true }
            return false
        }) {
            checklist.append(AdmissionChecklistItem(title: current.title, isDone: false))
        }
        if checklist.isEmpty, let first = stages.first {
            checklist = [AdmissionChecklistItem(title: first.title, isDone: false)]
        }

        return AdmissionProgressSnapshot(
            percent: percent,
            stepCurrent: stepCurrent,
            stepTotal: total,
            semesterLabel: semesterLabel,
            checklist: checklist
        )
    }

    static func semesterLabel(from notes: String?) -> String {
        guard let notes else { return "Набор" }
        if notes.contains("Осень 2024") { return "Набор Осень 2024" }
        if notes.contains("Весна 2025") { return "Набор Весна 2025" }
        if notes.contains("Семестр:") {
            let part = notes.split(separator: ";").first.map(String.init) ?? notes
            return part.replacingOccurrences(of: "Семестр:", with: "Набор").trimmingCharacters(in: .whitespaces)
        }
        return "Набор"
    }
}
