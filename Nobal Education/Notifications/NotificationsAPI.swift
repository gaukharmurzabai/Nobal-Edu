import Foundation

private struct NotificationOutRow: Decodable, Sendable {
    let id: String
    let title: String
    let body: String?
    let type: String
    let isRead: Bool
    let createdAt: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        body = try c.decodeIfPresent(String.self, forKey: .body)
        type = try c.decode(String.self, forKey: .type)
        isRead = try c.decode(Bool.self, forKey: .isRead)
        createdAt = try c.decode(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case body
        case type
        case isRead
        case createdAt
    }
}

private struct NotificationsListWireResponse: Decodable, Sendable {
    let success: Bool?
    let data: [NotificationOutRow]
}

/// Backend contract (OpenAPI `message.txt`):
/// - `GET /api/v1/notifications` — `page`, `page_size`
/// - `PATCH /api/v1/notifications/{notif_id}/read`
/// - `PATCH /api/v1/notifications/read-all`
final class NotificationsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(accessToken: String, filter: NotificationListFilter, page: Int = 1, pageSize: Int = 50) async throws -> [AppNotification] {
        var query: [URLQueryItem] = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "page_size", value: "\(pageSize)"),
        ]
        if let category = filter.queryParameter {
            query.append(URLQueryItem(name: "category", value: category))
        }

        let resp: NotificationsListWireResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Notifications.list,
            queryItems: query,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data.map(Self.mapRow)
    }

    func markRead(accessToken: String, id: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PATCH",
            path: BackendV1Paths.Notifications.markRead(id: id),
            body: EmptyJSON(),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    func unreadCount(accessToken: String) async throws -> Int {
        struct Wire: Decodable {
            let success: Bool?
            struct CountData: Decodable { let count: Int }
            let data: CountData?
        }
        let resp: Wire = try await client.request(
            "GET",
            path: BackendV1Paths.Notifications.unreadCount,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data?.count ?? 0
    }

    func markAllRead(accessToken: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PATCH",
            path: BackendV1Paths.Notifications.markAllRead,
            body: EmptyJSON(),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    private static func mapRow(_ row: NotificationOutRow) -> AppNotification {
        let category = mapCategory(row.type)
        let content = row.body ?? ""
        return AppNotification(
            id: row.id,
            category: category,
            iconType: nil,
            title: row.title,
            content: content,
            createdAt: row.createdAt,
            isRead: row.isRead
        )
    }

    private static func mapCategory(_ raw: String) -> NotificationCategory {
        let lower = raw.lowercased()
        if let exact = NotificationCategory(rawValue: lower) {
            return exact
        }
        if ["admission", "uni", "university", "deadline_app"].contains(lower) {
            return .admission
        }
        if ["task", "todo", "assignment"].contains(lower) {
            return .task
        }
        return .system
    }
}
