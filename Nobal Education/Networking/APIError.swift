import Foundation

struct APIErrorPayload: Decodable, Sendable {
    let success: Bool?
    /// Backend error envelope: { success: false, error: { code, message, details } }
    let apiError: APIErrorEnvelope?
    /// FastAPI validation fallback: { "detail": ... }
    let detail: AnyJSON?

    enum CodingKeys: String, CodingKey {
        case success
        case apiError = "error"
        case detail
    }

    static func fromEnvelope(_ err: APIErrorEnvelope?) -> APIErrorPayload? {
        guard let err else { return nil }
        return APIErrorPayload(
            success: false,
            apiError: err,
            detail: nil
        )
    }
}

enum APIError: Error, LocalizedError, Sendable {
    case invalidURL
    case transport(URLError)
    case decoding(Error, body: String?)
    case server(statusCode: Int, payload: APIErrorPayload?, body: String?)
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Неверный адрес API. Проверьте API_BASE_URL в Info.plist."
        case .transport(let e):
            return Self.userFacingTransportMessage(e)
        case .decoding(let e, let body):
            let detail = Self.decodingFailureDetail(e)
            let base = detail.map { "Не удалось разобрать ответ сервера: \($0)" }
                ?? "Не удалось разобрать ответ сервера: \(e.localizedDescription)"
            if let body, !body.isEmpty {
                let trimmed = body.count > 600 ? String(body.prefix(600)) + "…" : body
                return base + "\n\nФрагмент ответа:\n" + trimmed
            }
            return base
        case .server(let code, let payload, let body):
            if let offline = Self.devTunnelOfflineMessage(statusCode: code, body: body) {
                return offline
            }
            if let friendly = Self.userFacingServerMessage(statusCode: code) {
                return friendly
            }
            let msg = payload?.apiError?.message
            let c = payload?.apiError?.code
            if let msg, let c { return "\(msg) (\(c))" }
            if let msg { return msg }
            if let payload, payload.detail != nil {
                return "Ошибка сервера (\(code)). Проверьте введённые данные."
            }
            if let body, !body.isEmpty {
                let trimmed = body.count > 600 ? String(body.prefix(600)) + "…" : body
                return "Ошибка сервера (\(code)).\n\nОтвет:\n" + trimmed
            }
            return "Ошибка сервера (\(code))."
        case .unknown:
            return "Что-то пошло не так."
        }
    }

    /// Swift `DecodingError` → қайсы JSON өрісі сәйкес келмеді.
    private static func decodingFailureDetail(_ error: Error) -> String? {
        guard let decoding = error as? DecodingError else { return nil }
        switch decoding {
        case .keyNotFound(let key, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let whereAt = path.isEmpty ? "" : " (\(path))"
            return "в ответе нет поля «\(key.stringValue)»\(whereAt)"
        case .valueNotFound(let type, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let whereAt = path.isEmpty ? "" : " (\(path))"
            return "пустое значение для \(type)\(whereAt)"
        case .typeMismatch(let type, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            let whereAt = path.isEmpty ? "" : " (\(path))"
            return "неверный тип \(type)\(whereAt)"
        case .dataCorrupted(let context):
            return context.debugDescription
        @unknown default:
            return nil
        }
    }

    /// Түсінікті хабарламалар (прокси/nginx, таймаут, т.б.).
    private static func userFacingServerMessage(statusCode: Int) -> String? {
        switch statusCode {
        case 502:
            let base = "Сервер временно недоступен (502): API не отвечает или nginx не достучался до сервера. Проверьте, что сервер запущен (docker compose) и что в Info.plist верный API_BASE_URL."
            if Self.apiHostLooksLikeVolatileDevTunnel() {
                return base + Self.devTunnelStaleUrlHint()
            }
            return base
        case 503:
            return "Сервис перегружен или на обслуживании (503). Попробуйте через минуту."
        case 504:
            return "Шлюз не дождался ответа от сервера (504). Проверьте сеть и нагрузку на сервер."
        case 408:
            return "Истекло время ожидания запроса (408). Проверьте соединение и повторите."
        case 413:
            return "Файл слишком большой для сервера (413)."
        case 429:
            return "Слишком много запросов (429). Подождите немного и повторите."
        default:
            return nil
        }
    }

    /// Желі қателері (iOS кейде ағылшынша «The server isn't available» береді).
    private static func userFacingTransportMessage(_ error: URLError) -> String {
        switch error.code {
        case .notConnectedToInternet:
            return "Нет подключения к интернету. Включите Wi‑Fi или сотовые данные."
        case .cannotFindHost, .dnsLookupFailed:
            return "Сервер не найден: проверьте адрес в API_BASE_URL (домен, dev-туннель, VPN)." + Self.devTunnelStaleUrlHint()
        case .cannotConnectToHost:
            return "Не удаётся подключиться к серверу: за туннелем не слушает процесс (часто Docker API на другом порту), либо URL туннеля устарел. Проверьте: порт в `ngrok http <порт>` или `cloudflared tunnel --url http://127.0.0.1:<порт>` совпадает с портом API." + Self.devTunnelStaleUrlHint()
        case .dataNotAllowed:
            return "Запрос через сотовую сеть запрещён настройками. Включите мобильные данные для приложения или подключите Wi‑Fi."
        case .timedOut:
            return "Превышено время ожидания. Сервер не ответил — проверьте нагрузку и сеть, попробуйте снова." + Self.devTunnelStaleUrlHint()
        case .networkConnectionLost:
            return "Соединение прервалось. Проверьте сеть и повторите запрос."
        case .secureConnectionFailed, .serverCertificateUntrusted:
            return "Ошибка защищённого соединения (HTTPS). Проверьте сертификат и адрес API."
        case .cancelled:
            return "Запрос отменён."
        case .badURL:
            return "Неверный URL запроса. Проверьте API_BASE_URL."
        case .userAuthenticationRequired:
            return "Требуется авторизация в сети (например, Wi‑Fi с captive portal)."
        default:
            // Системное сөзді сақтап, қысқа түсінік қосамыз (ағылшынша хабарламалар үшін).
            let system = error.localizedDescription
            if system.lowercased().contains("server") && system.lowercased().contains("available") {
                return "Сервер сейчас недоступен: не отвечает по сети или адрес неверный. Проверьте API_BASE_URL и что локальный API слушает тот же порт, что указан в команде туннеля (ngrok / cloudflared)." + Self.devTunnelStaleUrlHint()
            }
            return "Сеть: \(system) (код \(error.code.rawValue))." + Self.devTunnelStaleUrlHint()
        }
    }

    /// Ngrok 404 + ERR_NGROK_3200: туннель жабылған немесе Info.plist ескірген.
    private static func devTunnelOfflineMessage(statusCode: Int, body: String?) -> String? {
        let host = AppConfig.apiBaseURL.host?.lowercased() ?? ""
        let bodyLower = body?.lowercased() ?? ""
        let ngrokSaysOffline = bodyLower.contains("err_ngrok")
            || bodyLower.contains("is offline")
            || bodyLower.contains("ngrok.com")
        guard host.contains("ngrok"), ngrokSaysOffline || statusCode == 404 else { return nil }
        return """
        Туннель ngrok не работает (адрес в Info.plist устарел или ngrok не запущен).

        Для cloudflared:
        1) Запустите локальный API (Docker и т.д.)
        2) Терминал: scripts/cloudflared-dev.sh <порт API>
        3) Скопируйте https://….trycloudflare.com из терминала
        4) Xcode → Info.plist → API_BASE_URL → этот URL (без / в конце)
        5) Product → Clean Build Folder (⇧⌘K), затем Run
        """
    }

    private static func apiHostLooksLikeVolatileDevTunnel() -> Bool {
        let host = AppConfig.apiBaseURL.host?.lowercased() ?? ""
        return host.contains("ngrok") || host.contains("trycloudflare.com")
    }

    /// Ngrok / Cloudflare Quick Tunnel әр рет жаңа поддомен береді — Info.plist-тегі URL ескірген болуы мүмкін.
    private static func devTunnelStaleUrlHint() -> String {
        let host = AppConfig.apiBaseURL.host?.lowercased() ?? ""
        if host.contains("ngrok") {
            return "\n\n— Ngrok: при каждом новом запуске `ngrok http …` появляется новая https://… ссылка. Вставьте её в Xcode → Info.plist → API_BASE_URL, сделайте Clean Build Folder (⇧⌘K) и Run.\n— Сверьте порт туннеля с портом Docker API (например `ngrok http 8000`, а контейнер на 8080 — будет ошибка)."
        }
        if host.contains("trycloudflare.com") {
            return "\n\n— Cloudflare Quick Tunnel: при каждом `cloudflared tunnel --url http://127.0.0.1:<порт>` появляется новый https://….trycloudflare.com. Вставьте его в Info.plist → API_BASE_URL, Clean Build Folder (⇧⌘K) и Run.\n— Сверьте порт с API (`scripts/cloudflared-dev.sh 8080` и т.п.)."
        }
        return ""
    }
}

