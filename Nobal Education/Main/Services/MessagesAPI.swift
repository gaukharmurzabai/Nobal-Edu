import Foundation

struct ConversationOut: Decodable, Sendable, Identifiable {
    let id: String
    let unreadCount: Int?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        unreadCount = try c.decodeIfPresent(Int.self, forKey: .unreadCount)
    }

    private enum CodingKeys: String, CodingKey {
        case id, unreadCount
    }
}

struct MessageOut: Decodable, Sendable, Identifiable {
    let id: String
    let senderId: String?
    let senderRole: String?
    let body: String
    let createdAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        if let uuid = try? c.decode(UUID.self, forKey: .senderId) {
            senderId = uuid.uuidString
        } else {
            senderId = try c.decodeIfPresent(String.self, forKey: .senderId)
        }
        senderRole = try c.decodeIfPresent(String.self, forKey: .senderRole)
        body = try c.decode(String.self, forKey: .body)
        createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
    }

    private enum CodingKeys: String, CodingKey {
        case id, senderId, senderRole, body, createdAt
    }
}

struct ConversationsResponse: Decodable, Sendable {
    let success: Bool?
    let data: [ConversationOut]
}

struct MessagesResponse: Decodable, Sendable {
    let success: Bool?
    let data: [MessageOut]
}

struct SendMessageBody: Encodable, Sendable {
    let body: String
}

final class MessagesAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func myConversation(accessToken: String) async throws -> APIEnvelope<ConversationOut> {
        try await client.request(
            "GET",
            path: BackendV1Paths.Messages.myConversations,
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func listMessages(accessToken: String, conversationId: String, limit: Int = 50, offset: Int = 0) async throws -> MessagesResponse {
        try await client.request(
            "GET",
            path: BackendV1Paths.Messages.messages(convoId: conversationId),
            queryItems: [
                URLQueryItem(name: "limit", value: "\(limit)"),
                URLQueryItem(name: "offset", value: "\(offset)"),
            ],
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func sendMessage(accessToken: String, conversationId: String, text: String) async throws -> APIEnvelope<MessageOut> {
        try await client.request(
            "POST",
            path: BackendV1Paths.Messages.messages(convoId: conversationId),
            body: SendMessageBody(body: text),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
    }

    func markRead(accessToken: String, conversationId: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "PATCH",
            path: BackendV1Paths.Messages.markRead(convoId: conversationId),
            body: EmptyJSON(),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }
}
