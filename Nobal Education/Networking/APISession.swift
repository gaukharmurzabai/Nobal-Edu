import Foundation

/// Access-token holder and refresh hooks for `APIClient` (401 → refresh → retry once).
actor APISession {
    static let shared = APISession()

    private var accessToken: String?
    private var refreshHandler: (@Sendable () async -> String?)?
    private var unauthorizedHandler: (@Sendable () async -> Void)?

    private init() {}

    func setAccessToken(_ token: String?) {
        accessToken = token
    }

    func setHandlers(
        refresh: @escaping @Sendable () async -> String?,
        onUnauthorized: @escaping @Sendable () async -> Void
    ) {
        refreshHandler = refresh
        unauthorizedHandler = onUnauthorized
    }

    func clear() {
        accessToken = nil
        refreshHandler = nil
        unauthorizedHandler = nil
    }

    func currentAccessToken() -> String? {
        accessToken
    }

    func refreshAccessToken() async -> String? {
        guard let refresh = refreshHandler else { return nil }
        let token = await refresh()
        if let token {
            accessToken = token
        }
        return token
    }

    func handleUnauthorized() async {
        await unauthorizedHandler?()
    }
}
