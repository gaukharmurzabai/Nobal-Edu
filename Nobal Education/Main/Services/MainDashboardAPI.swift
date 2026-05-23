import Foundation

final class MainDashboardAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func fetchCurrentUser(accessToken: String) async throws -> MainUserProfile {
        let resp: UserMeResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Users.me,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard let user = resp.data else { throw MainDashboardAPIError.missingData }
        return user
    }

    func listAlumni(accessToken: String) async throws -> [MainAlumniStory] {
        let resp: AlumniListResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Alumni.stories,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }

    func listFAQs(accessToken: String) async throws -> [MainFAQItem] {
        let resp: FAQListResponse = try await client.request(
            "GET",
            path: BackendV1Paths.FAQ.list,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }

    func listUniversities(accessToken: String, page: Int = 1, pageSize: Int = 8) async throws -> [MainUniversityItem] {
        let query = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "page_size", value: "\(pageSize)"),
        ]
        let resp: PaginatedUniversitiesResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Universities.list,
            queryItems: query,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }

    func listCalendarEvents(accessToken: String, from: Date?, to: Date?) async throws -> [MainCalendarEvent] {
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
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }
}
