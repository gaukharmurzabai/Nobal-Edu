import Foundation

// MARK: - API envelope (backend contract)

struct APIEnvelope<Data: Decodable & Sendable>: Decodable, Sendable {
    let success: Bool
    let data: Data?
    let error: APIErrorEnvelope?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        success = try c.decodeIfPresent(Bool.self, forKey: .success) ?? true
        data = try c.decodeIfPresent(Data.self, forKey: .data)
        error = try c.decodeIfPresent(APIErrorEnvelope.self, forKey: .error)
    }

    private enum CodingKeys: String, CodingKey {
        case success, data, error
    }
}

struct APIErrorEnvelope: Decodable, Sendable {
    let code: String?
    let message: String?
    let details: AnyJSON?
}

enum AnyJSON: Decodable, Sendable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: AnyJSON])
    case array([AnyJSON])
    case null

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null; return }
        if let v = try? c.decode(Bool.self) { self = .bool(v); return }
        if let v = try? c.decode(Double.self) { self = .number(v); return }
        if let v = try? c.decode(String.self) { self = .string(v); return }
        if let v = try? c.decode([String: AnyJSON].self) { self = .object(v); return }
        if let v = try? c.decode([AnyJSON].self) { self = .array(v); return }
        self = .null
    }
}

// MARK: - Requests

struct RegisterRequest: Encodable, Sendable {
    let email: String
    let fullName: String
    let password: String
    let groupType: String
    let courseYear: Int
    let gpa: Double?
    let ieltsPassed: Bool?
    let ieltsScore: Double?
    let satPassed: Bool?
    let satScore: Int?
}

struct LoginRequest: Encodable, Sendable {
    let email: String
    let password: String
}

struct RefreshRequest: Encodable, Sendable {
    let refreshToken: String
}

struct ForgotPasswordRequest: Encodable, Sendable {
    let email: String
}

struct ResetPasswordRequest: Encodable, Sendable {
    let email: String
    let otp: String
    let newPassword: String
}

struct ChangePasswordRequest: Encodable, Sendable {
    let oldPassword: String
    let newPassword: String
}

struct LogoutRequest: Encodable, Sendable {
    let refreshToken: String
}

// MARK: - Responses

struct AuthTokens: Codable, Sendable, Equatable {
    let accessToken: String
    let refreshToken: String
}

struct AuthUser: Decodable, Sendable {
    let id: String
    let email: String
    let fullName: String?
    let role: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let uuid = try? c.decode(UUID.self, forKey: .id) {
            id = uuid.uuidString
        } else {
            id = try c.decode(String.self, forKey: .id)
        }
        email = try c.decode(String.self, forKey: .email)
        fullName = try c.decodeIfPresent(String.self, forKey: .fullName)
        role = try c.decodeIfPresent(String.self, forKey: .role)
    }

    private enum CodingKeys: String, CodingKey {
        case id, email, fullName, role
    }
}

struct AuthData: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String
    let sessionId: String?
    let user: AuthUser?

    var tokens: AuthTokens { .init(accessToken: accessToken, refreshToken: refreshToken) }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try c.decode(String.self, forKey: .accessToken)
        refreshToken = try c.decode(String.self, forKey: .refreshToken)
        user = try c.decodeIfPresent(AuthUser.self, forKey: .user)
        if let uuid = try? c.decode(UUID.self, forKey: .sessionId) {
            sessionId = uuid.uuidString
        } else {
            sessionId = try c.decodeIfPresent(String.self, forKey: .sessionId)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case accessToken, refreshToken, sessionId, user
    }
}

struct AuthSession: Sendable {
    let tokens: AuthTokens
    let userId: String
    let sessionId: String?
}

struct RefreshData: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String
    let sessionId: String?

    var tokens: AuthTokens { .init(accessToken: accessToken, refreshToken: refreshToken) }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        accessToken = try c.decode(String.self, forKey: .accessToken)
        refreshToken = try c.decode(String.self, forKey: .refreshToken)
        if let uuid = try? c.decode(UUID.self, forKey: .sessionId) {
            sessionId = uuid.uuidString
        } else {
            sessionId = try c.decodeIfPresent(String.self, forKey: .sessionId)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case accessToken, refreshToken, sessionId
    }
}

struct MessageResponse: Decodable, Sendable {
    let message: String?
}

// MARK: - Keychain JSON

enum AuthJSON {
    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    static func encodeTokens(_ tokens: AuthTokens) throws -> Data {
        try encoder.encode(tokens)
    }

    static func decodeTokens(_ data: Data) throws -> AuthTokens {
        try decoder.decode(AuthTokens.self, from: data)
    }
}
