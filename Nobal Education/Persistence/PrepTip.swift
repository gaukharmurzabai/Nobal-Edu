import Foundation
import SwiftData

/// `GET /api/v1/*` жоқ — кеңестер локальді (Calendar таб).
@Model
final class PrepTip {
    var title: String
    var body: String
    var sortOrder: Int
    var updatedAt: Date

    init(title: String, body: String, sortOrder: Int, updatedAt: Date = .now) {
        self.title = title
        self.body = body
        self.sortOrder = sortOrder
        self.updatedAt = updatedAt
    }
}
