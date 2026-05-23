import Foundation
import SwiftData
import SwiftUI

@MainActor
enum LocalContentStore {
    private static let prepTipsSeededKey = "local.prepTips.seeded"

    static func seedIfNeeded(context: ModelContext) {
        seedPrepTipsIfNeeded(context: context)
    }

    static func seedPrepTipsIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: prepTipsSeededKey) else { return }
        let descriptor = FetchDescriptor<PrepTip>()
        let existing = (try? context.fetch(descriptor)) ?? []
        guard existing.isEmpty else {
            UserDefaults.standard.set(true, forKey: prepTipsSeededKey)
            return
        }

        let seeds: [(String, String)] = [
            (
                "Как готовиться к SAT Math",
                "Уделите внимание геометрии. Около 30% сегодняшних вопросов связаны с этой темой."
            ),
            (
                "Письменная часть IELTS",
                "Для задания 2 — 4 абзаца: вступление, 2 основных, заключение. Пишите 2 эссе в неделю."
            ),
            (
                "Дедлайн по документам",
                "Отправьте транскрипт и мотивационное письмо за 2 недели до дедлайна."
            ),
        ]

        for (index, seed) in seeds.enumerated() {
            context.insert(PrepTip(title: seed.0, body: seed.1, sortOrder: index))
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: prepTipsSeededKey)
    }

    static func fetchPrepTips(context: ModelContext) -> [PrepTip] {
        let descriptor = FetchDescriptor<PrepTip>(sortBy: [SortDescriptor(\.sortOrder)])
        return (try? context.fetch(descriptor)) ?? []
    }

    static func saveAdmissionProgress(
        _ snapshot: AdmissionProgressSnapshot,
        context: ModelContext
    ) {
        let checklistData = (try? JSONEncoder().encode(
            snapshot.checklist.map { ChecklistCodable(title: $0.title, isDone: $0.isDone) }
        ))
        let json = checklistData.flatMap { String(data: $0, encoding: .utf8) } ?? "[]"

        let descriptor = FetchDescriptor<CachedAdmissionProgress>()
        if let existing = try? context.fetch(descriptor).first {
            existing.updatedAt = .now
            existing.percent = snapshot.percent
            existing.stepCurrent = snapshot.stepCurrent
            existing.stepTotal = snapshot.stepTotal
            existing.semesterLabel = snapshot.semesterLabel
            existing.checklistJSON = json
        } else {
            context.insert(
                CachedAdmissionProgress(
                    percent: snapshot.percent,
                    stepCurrent: snapshot.stepCurrent,
                    stepTotal: snapshot.stepTotal,
                    semesterLabel: snapshot.semesterLabel,
                    checklistJSON: json
                )
            )
        }
        try? context.save()
    }

    static func loadCachedAdmissionProgress(context: ModelContext) -> AdmissionProgressSnapshot? {
        guard let row = try? context.fetch(FetchDescriptor<CachedAdmissionProgress>()).first else {
            return nil
        }
        let items: [AdmissionChecklistItem]
        if let data = row.checklistJSON.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([ChecklistCodable].self, from: data) {
            items = decoded.map { AdmissionChecklistItem(title: $0.title, isDone: $0.isDone) }
        } else {
            items = []
        }
        return AdmissionProgressSnapshot(
            percent: row.percent,
            stepCurrent: row.stepCurrent,
            stepTotal: row.stepTotal,
            semesterLabel: row.semesterLabel,
            checklist: items
        )
    }

    private struct ChecklistCodable: Codable {
        let title: String
        let isDone: Bool
    }
}
