import Foundation

/// Назначение роудмапа студенту (`POST /roadmaps/{id}/assign`) + выбор шаблона под ВУЗ.
enum RoadmapAssignHelper {
    static func fetchCatalog(accessToken: String, api: RoadmapsAPI = RoadmapsAPI()) async throws -> [RoadmapOut] {
        var page = 1
        var all: [RoadmapOut] = []
        repeat {
            let resp = try await api.list(accessToken: accessToken, page: page, pageSize: 50)
            all.append(contentsOf: resp.data)
            let pageSize = resp.meta.pageSize
            let total = resp.meta.total
            if page * pageSize >= total || resp.data.isEmpty { break }
            page += 1
        } while page <= 10
        return all
    }

    static func bestMatch(for university: UniversityCatalogItem, in catalog: [RoadmapOut]) -> RoadmapOut? {
        let name = university.name.lowercased()
        let short = name
            .replacingOccurrences(of: " university", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let scored = catalog.map { roadmap -> (RoadmapOut, Int) in
            let title = roadmap.title.lowercased()
            let desc = (roadmap.description ?? "").lowercased()
            var score = 0
            if title.contains(short) || short.contains(title.prefix(min(12, title.count))) { score += 10 }
            if name.contains(title) || title.contains(name.prefix(10)) { score += 8 }
            if desc.contains(short) { score += 4 }
            if (roadmap.targetType ?? "").lowercased().contains("university") { score += 2 }
            if title.contains("поступлен") || title.contains("admission") { score += 1 }
            return (roadmap, score)
        }
        .sorted { $0.1 > $1.1 }

        if let best = scored.first, best.1 > 0 { return best.0 }
        return catalog.first
    }

    @discardableResult
    static func assign(
        accessToken: String,
        studentId: String,
        university: UniversityCatalogItem,
        api: RoadmapsAPI = RoadmapsAPI()
    ) async throws -> String {
        let catalog = try await fetchCatalog(accessToken: accessToken, api: api)
        guard let roadmap = bestMatch(for: university, in: catalog) else {
            throw RoadmapAssignError.noTemplates
        }
        try await api.assign(
            accessToken: accessToken,
            roadmapId: roadmap.id,
            studentId: studentId,
            universityId: university.id
        )
        return roadmap.id
    }

    /// Активный `roadmap_id` студента; при отсутствии — назначает лучший шаблон.
    static func resolveActiveRoadmapId(
        accessToken: String,
        studentId: String,
        university: UniversityCatalogItem,
        api: RoadmapsAPI = RoadmapsAPI()
    ) async throws -> String {
        let existing = try await api.studentRoadmaps(accessToken: accessToken, studentId: studentId)
        if let active = existing.first(where: { $0.isActive }),
           let id = active.roadmapId, !id.isEmpty {
            return id
        }
        if let any = existing.first(where: { ($0.roadmapId ?? "").isEmpty == false }),
           let id = any.roadmapId {
            return id
        }
        return try await assign(accessToken: accessToken, studentId: studentId, university: university, api: api)
    }
}

enum RoadmapAssignError: LocalizedError {
    case noTemplates

    var errorDescription: String? {
        switch self {
        case .noTemplates:
            return "На сервере нет шаблонов роудмапа. Запустите seed: docker compose exec -e PYTHONPATH=/app api python scripts/seed_data.py"
        }
    }
}
