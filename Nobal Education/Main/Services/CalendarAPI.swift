import Foundation

struct CalendarEventCreateBody: Encodable, Sendable {
    let title: String
    let description: String?
    let eventType: String
    let startTime: String
    let endTime: String?
    let allDay: Bool
    let color: String?
}

struct CalendarEventUpdateBody: Encodable, Sendable {
    let title: String?
    let description: String?
    let eventType: String?
    let startTime: String?
    let endTime: String?
    let allDay: Bool?
    let color: String?
}

final class CalendarAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(
        accessToken: String,
        from: Date?,
        to: Date?
    ) async throws -> [MainCalendarEvent] {
        var query: [URLQueryItem] = []
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let from {
            query.append(URLQueryItem(name: "from", value: iso.string(from: from)))
        }
        if let to {
            query.append(URLQueryItem(name: "to", value: iso.string(from: to)))
        }

        let resp: CalendarEventsResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Calendar.events,
            queryItems: query,
            headers: authorized(accessToken)
        )
        return resp.data
    }

    func create(accessToken: String, body: CalendarEventCreateBody) async throws -> MainCalendarEvent {
        let resp: APIEnvelope<MainCalendarEvent> = try await client.request(
            "POST",
            path: BackendV1Paths.Calendar.events,
            body: body,
            headers: authorized(accessToken)
        )
        guard resp.success, let event = resp.data else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return event
    }

    func update(accessToken: String, eventId: String, body: CalendarEventUpdateBody) async throws -> MainCalendarEvent {
        let resp: APIEnvelope<MainCalendarEvent> = try await client.request(
            "PUT",
            path: BackendV1Paths.Calendar.event(id: eventId),
            body: body,
            headers: authorized(accessToken)
        )
        guard resp.success, let event = resp.data else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return event
    }

    func delete(accessToken: String, eventId: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "DELETE",
            path: BackendV1Paths.Calendar.event(id: eventId),
            headers: authorized(accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    private func authorized(_ accessToken: String) -> [String: String] {
        APIAuthorization.bearerHeaders(accessToken: accessToken)
    }
}
