import Foundation

struct RoadmapOut: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let description: String?
    let targetType: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        targetType = try c.decodeIfPresent(String.self, forKey: .targetType)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, description, targetType
    }
}

struct RoadmapTemplateTaskOut: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let description: String?
    let orderIndex: Int

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        description = try c.decodeIfPresent(String.self, forKey: .description)
        orderIndex = try c.decode(Int.self, forKey: .orderIndex)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, description, orderIndex
    }
}

struct StudentRoadmapOut: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let roadmapId: String?
    let isActive: Bool

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        title = try c.decode(String.self, forKey: .title)
        if let uuid = try? c.decode(UUID.self, forKey: .roadmapId) {
            roadmapId = uuid.uuidString
        } else {
            roadmapId = try c.decodeIfPresent(String.self, forKey: .roadmapId)
        }
        isActive = try c.decode(Bool.self, forKey: .isActive)
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, roadmapId, isActive
    }
}

struct PaginatedRoadmapsResponse: Decodable, Sendable {
    let success: Bool?
    let data: [RoadmapOut]
    let meta: PaginatedMeta
}

struct RoadmapDetailWire: Decodable, Sendable {
    struct Detail: Decodable, Sendable {
        let roadmap: RoadmapOut
        let templateTasks: [RoadmapTemplateTaskOut]
    }
    let success: Bool?
    let data: Detail?
}

struct StudentRoadmapsResponse: Decodable, Sendable {
    let success: Bool?
    let data: [StudentRoadmapOut]
}

final class RoadmapsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(accessToken: String, page: Int = 1, pageSize: Int = 30) async throws -> PaginatedRoadmapsResponse {
        try await client.request(
            "GET",
            path: BackendV1Paths.Roadmaps.list,
            queryItems: [
                URLQueryItem(name: "page", value: "\(page)"),
                URLQueryItem(name: "page_size", value: "\(pageSize)"),
            ],
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func detail(accessToken: String, roadmapId: String) async throws -> RoadmapDetailWire {
        try await client.request(
            "GET",
            path: BackendV1Paths.Roadmaps.detail(id: roadmapId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func studentRoadmaps(accessToken: String, studentId: String) async throws -> [StudentRoadmapOut] {
        let resp: StudentRoadmapsResponse = try await client.request(
            "GET",
            path: BackendV1Paths.Students.roadmaps(studentId: studentId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data
    }

    func assign(
        accessToken: String,
        roadmapId: String,
        studentId: String,
        universityId: String?
    ) async throws {
        let body = RoadmapAssignBody(studentId: studentId, universityId: universityId, isActive: true)
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "POST",
            path: BackendV1Paths.Roadmaps.assign(id: roadmapId),
            body: body,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }
}

struct RoadmapAssignBody: Encodable, Sendable {
    let studentId: String
    let universityId: String?
    let isActive: Bool?

    enum CodingKeys: String, CodingKey {
        case studentId, universityId, isActive
    }
}
