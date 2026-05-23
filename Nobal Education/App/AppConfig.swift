import Foundation
import UIKit

enum AppConfig {
    /// Коммерциялық режим: auth әрқашан backend API арқылы жұмыс істейді.
    static let isAuthEnabled: Bool = true

    /// Fallback when `API_BASE_URL` is missing or invalid (`APIConfigBanner` stays visible).
    private static let placeholderAPIBaseURL = URL(string: "https://example.com")!

    /// `Info.plist`-тен оқылатын API base URL (соңғы `/` қабылданады — `URLSession` пен path бірігуі үшін).
    static var apiBaseURL: URL {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
              let url = parseAPIBaseURL(raw) else {
            return placeholderAPIBaseURL
        }
        return url
    }

    static var isAPIBaseURLPlaceholder: Bool {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String else { return true }
        return parseAPIBaseURL(raw.trimmingCharacters(in: .whitespacesAndNewlines)) == nil
    }

    /// Бір ғана URL қабылдайды; қате қойылғанда (бірнеше жол) бірінші `https://` сілтемесін алады.
    private static func parseAPIBaseURL(_ raw: String) -> URL? {
        let trimmedRaw = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = trimmedRaw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for line in lines {
            let candidate = line
                .replacingOccurrences(of: "^v\\s+", with: "", options: .regularExpression)
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let url = URL(string: candidate),
               let scheme = url.scheme?.lowercased(),
               scheme == "https" || scheme == "http",
               url.host != nil {
                return url
            }
        }

        if let match = trimmedRaw.range(
            of: #"https?://[^\s<>"']+"#,
            options: .regularExpression
        ) {
            let snippet = String(trimmedRaw[match]).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if let url = URL(string: snippet), url.host != nil { return url }
        }

        return nil
    }

    /// Standard client headers (MOBILE_INTEGRATION.md §5).
    static var standardClientHeaders: [String: String] {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1"
        let lang = Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "ru"
        var headers: [String: String] = [
            "Accept-Language": String(lang),
            "X-Client-Version": version,
            "X-Platform": "ios",
            "X-Device-Name": UIDevice.current.model,
        ]
        if let sessionId = AuthSessionMetadata.storedSessionId {
            headers["X-Session-Id"] = sessionId
        }
        return headers
    }
}

/// Persisted auth session row id from backend (`TokenResponse.session_id`).
enum AuthSessionMetadata {
    private static let sessionIdKey = "auth.sessionId"

    static var storedSessionId: String? {
        UserDefaults.standard.string(forKey: sessionIdKey)
    }

    static func save(sessionId: String?) {
        if let sessionId, !sessionId.isEmpty {
            UserDefaults.standard.set(sessionId, forKey: sessionIdKey)
        } else {
            UserDefaults.standard.removeObject(forKey: sessionIdKey)
        }
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: sessionIdKey)
    }
}

