import Foundation

struct NewsOut: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let body: String
    let category: String
    let eventDate: String?
    let coverUrl: String?
    let createdAt: String

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        body = try c.decode(String.self, forKey: .body)
        category = try c.decode(String.self, forKey: .category)
        eventDate = try c.decodeIfPresent(String.self, forKey: .eventDate)
        coverUrl = try c.decodeIfPresent(String.self, forKey: .coverUrl)
        createdAt = try c.decode(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, body, category, eventDate, coverUrl, createdAt
    }

    var categoryLabel: String {
        switch category {
        case "deadline": return "Дедлайн"
        case "olympiad": return "Олимпиада"
        case "hackathon": return "Хакатон"
        case "summer_camp": return "Лагерь"
        case "webinar": return "Вебинар"
        case "internship": return "Стажировка"
        case "university_news": return "ВУЗ"
        default: return "Новость"
        }
    }
}

struct PaginatedNewsResponse: Decodable, Sendable {
    let success: Bool?
    let data: [NewsOut]
    let meta: PaginatedMeta
}

struct NewsDetailResponse: Decodable, Sendable {
    let success: Bool?
    let data: NewsOut?
}

final class NewsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(
        accessToken: String,
        page: Int = 1,
        pageSize: Int = 20,
        upcoming: Bool? = nil
    ) async throws -> PaginatedNewsResponse {
        var query = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "page_size", value: "\(pageSize)"),
        ]
        if let upcoming {
            query.append(URLQueryItem(name: "upcoming", value: upcoming ? "true" : "false"))
        }
        return try await client.request(
            "GET",
            path: BackendV1Paths.News.list,
            queryItems: query,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func detail(accessToken: String, newsId: String) async throws -> NewsOut {
        let resp: NewsDetailResponse = try await client.request(
            "GET",
            path: BackendV1Paths.News.detail(id: newsId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: nil, body: nil)
        }
        return data
    }
}
