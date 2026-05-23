import Foundation

/// Shared authorized request headers for `/api/v1/*` calls.
enum APIAuthorization {
    static func bearerHeaders(accessToken: String) -> [String: String] {
        var headers = ["Authorization": "Bearer \(accessToken)"]
        headers.merge(AppConfig.standardClientHeaders) { _, new in new }
        return headers
    }
}
