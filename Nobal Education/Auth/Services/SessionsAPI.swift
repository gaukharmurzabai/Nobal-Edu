import Foundation

struct AuthSessionOut: Decodable, Sendable, Identifiable {
    let id: String
    let deviceLabel: String?
    let platform: String?
    let createdAt: String
    let expiresAt: String
    let isCurrent: Bool

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        deviceLabel = try c.decodeIfPresent(String.self, forKey: .deviceLabel)
        platform = try c.decodeIfPresent(String.self, forKey: .platform)
        createdAt = try c.decode(String.self, forKey: .createdAt)
        expiresAt = try c.decode(String.self, forKey: .expiresAt)
        isCurrent = try c.decodeIfPresent(Bool.self, forKey: .isCurrent) ?? false
    }

    private enum CodingKeys: String, CodingKey {
        case id, deviceLabel, platform, createdAt, expiresAt, isCurrent
    }
}

final class SessionsAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func list(accessToken: String) async throws -> [AuthSessionOut] {
        let resp: APIEnvelope<[AuthSessionOut]> = try await client.request(
            "GET",
            path: BackendV1Paths.Auth.sessions,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        return resp.data ?? []
    }

    func revoke(accessToken: String, sessionId: String) async throws {
        let _: APIEnvelope<AnyJSON?> = try await client.request(
            "DELETE",
            path: BackendV1Paths.Auth.session(id: sessionId),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }
}
