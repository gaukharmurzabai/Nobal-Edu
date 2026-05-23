import Foundation

/// Docker OpenAPI (`GET /api/openapi.json`) бойынша клиенттегі әр функцияның көзі.
enum LocalOfflineFeature: String, CaseIterable, Sendable {
    case quickNotes
    case prepTips
    case calendarTasksLocal
    case admissionProgressCache
    case universityCatalogFallback
    case alumniBundledFallback
    case conductorProfileStatic
    case activeSessionsAPI
    case studyMaterialsGrid

    /// Backend-те endpoint жоқ — тек SwiftData / bundled / cache.
    var usesSwiftDataOrLocalOnly: Bool {
        switch self {
        case .quickNotes, .prepTips, .calendarTasksLocal, .admissionProgressCache:
            return true
        case .universityCatalogFallback, .alumniBundledFallback, .conductorProfileStatic,
             .activeSessionsAPI, .studyMaterialsGrid:
            return false
        }
    }

    var featureDescription: String {
        switch self {
        case .quickNotes:
            return "Быстрые заметки — SwiftData, без синхронизации"
        case .prepTips:
            return "Советы по подготовке — SwiftData (seed), без API"
        case .calendarTasksLocal:
            return "Локальные задачи календаря — SwiftData + API tasks"
        case .admissionProgressCache:
            return "Прогресс поступления — из API, кэш SwiftData"
        case .universityCatalogFallback:
            return "Каталог ВУЗов — API + встроенный каталог"
        case .alumniBundledFallback:
            return "Истории выпускников — API + встроенные аватары"
        case .conductorProfileStatic:
            return "Профиль консультанта — API, чат и запись"
        case .activeSessionsAPI:
            return "Активные сессии — GET /auth/sessions, revoke по id"
        case .studyMaterialsGrid:
            return "Учебные материалы — API нет (документы — отдельный endpoint)"
        }
    }
}
