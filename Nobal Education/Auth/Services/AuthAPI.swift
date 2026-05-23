import Foundation

final class AuthAPI: @unchecked Sendable {
    private let client: APIClient

    init(client: APIClient = APIClient()) {
        self.client = client
    }

    func register(
        email: String,
        fullName: String,
        groupType: String,
        courseYear: Int,
        password: String
    ) async throws -> AuthSession {
        let resp: APIEnvelope<AuthData> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.register,
            body: RegisterRequest(
                email: email,
                fullName: fullName,
                password: password,
                groupType: groupType,
                courseYear: courseYear,
                gpa: nil,
                ieltsPassed: nil,
                ieltsScore: nil,
                satPassed: nil,
                satScore: nil
            )
        )
        guard resp.success, let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        guard let userId = data.user?.id else {
            throw APIError.decoding(
                DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Missing user id")),
                body: nil
            )
        }
        return AuthSession(tokens: data.tokens, userId: userId, sessionId: data.sessionId)
    }

    func login(email: String, password: String) async throws -> AuthSession {
        let resp: APIEnvelope<AuthData> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.login,
            body: LoginRequest(email: email, password: password)
        )
        guard resp.success, let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        guard let userId = data.user?.id else {
            throw APIError.decoding(
                DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Missing user id")),
                body: nil
            )
        }
        return AuthSession(tokens: data.tokens, userId: userId, sessionId: data.sessionId)
    }

    func refresh(refreshToken: String) async throws -> RefreshData {
        let resp: APIEnvelope<RefreshData> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.refresh,
            body: RefreshRequest(refreshToken: refreshToken)
        )
        guard resp.success, let data = resp.data else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return data
    }

    func logout(accessToken: String, refreshToken: String) async throws {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.logout,
            body: LogoutRequest(refreshToken: refreshToken),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
    }

    func forgotPassword(email: String) async throws -> MessageResponse {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.forgotPassword,
            body: ForgotPasswordRequest(email: email)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return MessageResponse(message: nil)
    }

    func resetPassword(email: String, otp: String, newPassword: String) async throws -> MessageResponse {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.resetPassword,
            body: ResetPasswordRequest(email: email, otp: otp, newPassword: newPassword)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return MessageResponse(message: nil)
    }

    func changePassword(accessToken: String, oldPassword: String, newPassword: String) async throws -> MessageResponse {
        let resp: APIEnvelope<AnyJSON?> = try await client.request(
            "POST",
            path: BackendV1Paths.Auth.changePassword,
            body: ChangePasswordRequest(oldPassword: oldPassword, newPassword: newPassword),
            headers: APIAuthorization.bearerHeaders(accessToken: accessToken)
        )
        guard resp.success else {
            throw APIError.server(statusCode: 200, payload: .fromEnvelope(resp.error), body: nil)
        }
        return MessageResponse(message: nil)
    }
}
