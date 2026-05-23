import Foundation

private struct EmptyBody: Encodable {}

#if DEBUG
private func apiDebugLog(_ message: String) {
    print("[APIClient] \(message)")
}

private func redactedHeaderSummary(_ headers: [String: String]) -> String {
    headers
        .sorted(by: { $0.key.lowercased() < $1.key.lowercased() })
        .map { key, value in
            if key.lowercased() == "authorization" {
                return "\(key): Bearer <redacted>"
            }
            return "\(key): \(value)"
        }
        .joined(separator: " | ")
}
#else
private func apiDebugLog(_ message: String) {}
private func redactedHeaderSummary(_: [String: String]) -> String { "" }
#endif

final class APIClient: @unchecked Sendable {
    private let baseURL: URL
    private let session: URLSession
    private let jsonDecoder: JSONDecoder
    private let jsonEncoder: JSONEncoder

    init(
        baseURL: URL = AppConfig.apiBaseURL,
        session: URLSession = .shared,
        jsonDecoder: JSONDecoder = JSONDecoder(),
        jsonEncoder: JSONEncoder = JSONEncoder()
    ) {
        self.baseURL = baseURL
        self.session = session

        jsonDecoder.keyDecodingStrategy = .convertFromSnakeCase
        jsonEncoder.keyEncodingStrategy = .convertToSnakeCase
        self.jsonDecoder = jsonDecoder
        self.jsonEncoder = jsonEncoder
    }

    private func mergedHeaders(with headers: [String: String]) -> [String: String] {
        var out = AppConfig.standardClientHeaders
        out.merge(headers) { _, new in new }
        // Кейбір прокси/ngrok HTML береді, егер User-Agent бос болса.
        if out["User-Agent"] == nil {
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1"
            let bundle = Bundle.main.bundleIdentifier ?? "NobalEducation"
            out["User-Agent"] = "\(bundle)/\(version) (iOS)"
        }
        // Ngrok Free: HTML interstitial-ды JSON API үшін өшіру (DEBUG/RELEASE екеуінде).
        if let host = baseURL.host?.lowercased(),
           Self.hostLooksLikeNgrok(host),
           out["ngrok-skip-browser-warning"] == nil {
            out["ngrok-skip-browser-warning"] = "true"
        }
        return out
    }

    /// ngrok-free.app, ngrok-free.dev, ngrok.io, ngrok.app (кейбір аккаунттар).
    private static func hostLooksLikeNgrok(_ host: String) -> Bool {
        host.contains("ngrok")
    }

    private func buildURL(path: String, queryItems: [URLQueryItem]) -> URL {
        var url = baseURL
        let normalizedPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        url.append(path: normalizedPath)
        guard !queryItems.isEmpty else { return url }
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        var merged = components.queryItems ?? []
        merged.append(contentsOf: queryItems)
        components.queryItems = merged
        return components.url ?? url
    }

    func request<Body: Encodable, Response: Decodable>(
        _ method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        body: Body?,
        headers: [String: String] = [:]
    ) async throws -> Response {
        let payload = body
        return try await performAuthorizedRequest(
            method: method,
            path: path,
            queryItems: queryItems,
            headers: headers,
            buildBody: {
                guard let payload else { return nil }
                return try jsonEncoder.encode(payload)
            },
            hasBody: payload != nil
        )
    }

    private func performAuthorizedRequest<Response: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        headers: [String: String],
        buildBody: () throws -> Data?,
        hasBody: Bool
    ) async throws -> Response {
        var merged = mergedHeaders(with: headers)
        let isAuthorized = merged.keys.contains { $0.lowercased() == "authorization" }

        do {
            return try await performRequest(
                method: method,
                path: path,
                queryItems: queryItems,
                headers: merged,
                buildBody: buildBody,
                hasBody: hasBody
            )
        } catch APIError.server(let code, _, _) where code == 401 && isAuthorized {
            if let refreshed = await APISession.shared.refreshAccessToken() {
                merged["Authorization"] = "Bearer \(refreshed)"
                do {
                    return try await performRequest(
                        method: method,
                        path: path,
                        queryItems: queryItems,
                        headers: merged,
                        buildBody: buildBody,
                        hasBody: hasBody
                    )
                } catch APIError.server(let retryCode, _, _) where retryCode == 401 {
                    await APISession.shared.handleUnauthorized()
                    throw APIError.server(statusCode: 401, payload: nil, body: nil)
                }
            } else {
                await APISession.shared.handleUnauthorized()
            }
            throw APIError.server(statusCode: 401, payload: nil, body: nil)
        }
    }

    private func performRequest<Response: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        headers: [String: String],
        buildBody: () throws -> Data?,
        hasBody: Bool
    ) async throws -> Response {
        do {
            return try await performSingleHTTPRequest(
                method: method,
                path: path,
                queryItems: queryItems,
                headers: headers,
                buildBody: buildBody,
                hasBody: hasBody
            )
        } catch let e as APIError {
            throw e
        } catch let e as URLError {
            apiDebugLog("  transport: code=\(e.code.rawValue) \(e.localizedDescription)")
            throw APIError.transport(e)
        }
    }

    /// GET/HEAD/DELETE үшін 502/503/504 кезінде қысқа қайта байланысу.
    private func performSingleHTTPRequest<Response: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        headers: [String: String],
        buildBody: () throws -> Data?,
        hasBody: Bool
    ) async throws -> Response {
        let maxAttempts = Self.isIdempotentHTTPMethod(method) ? 3 : 1
        var lastError: Error?

        for attempt in 0..<maxAttempts {
            do {
                return try await executeHTTPDataRequest(
                    method: method,
                    path: path,
                    queryItems: queryItems,
                    headers: headers,
                    buildBody: buildBody,
                    hasBody: hasBody
                )
            } catch let api as APIError {
                lastError = api
                if attempt + 1 < maxAttempts,
                   case .server(let code, _, _) = api,
                   Self.shouldRetryTransientHTTPStatus(code) {
                    let delayNs = UInt64(400_000_000 * UInt64(attempt + 1))
                    apiDebugLog("  HTTP \(code) — қайта байланысу \(attempt + 2)/\(maxAttempts)")
                    try await Task.sleep(nanoseconds: delayNs)
                    continue
                }
                throw api
            } catch {
                throw error
            }
        }

        throw lastError ?? APIError.unknown
    }

    private func executeHTTPDataRequest<Response: Decodable>(
        method: String,
        path: String,
        queryItems: [URLQueryItem],
        headers: [String: String],
        buildBody: () throws -> Data?,
        hasBody: Bool
    ) async throws -> Response {
        let url = buildURL(path: path, queryItems: queryItems)

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        for (k, v) in headers {
            req.setValue(v, forHTTPHeaderField: k)
        }

        if hasBody {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try buildBody()
        }

        let headerLog = redactedHeaderSummary(headers)
        apiDebugLog("→ \(method) \(url.absoluteString)")
        if !headerLog.isEmpty { apiDebugLog("  headers: \(headerLog)") }

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.unknown }

        apiDebugLog("← HTTP \(http.statusCode), \(data.count) bytes")

        if !(200...299).contains(http.statusCode) {
            let payload = try? jsonDecoder.decode(APIErrorPayload.self, from: data)
            let bodyText = String(data: data, encoding: .utf8)
            if let bodyText, !bodyText.isEmpty {
                let preview = bodyText.count > 800 ? String(bodyText.prefix(800)) + "…" : bodyText
                apiDebugLog("  error body: \(preview)")
            }
            throw APIError.server(statusCode: http.statusCode, payload: payload, body: bodyText)
        }

        do {
            return try jsonDecoder.decode(Response.self, from: data)
        } catch {
            let bodyText = String(data: data, encoding: .utf8)
            apiDebugLog("  decode failed: \(error.localizedDescription)")
            if let bodyText, !bodyText.isEmpty {
                let preview = bodyText.count > 800 ? String(bodyText.prefix(800)) + "…" : bodyText
                apiDebugLog("  response body: \(preview)")
            }
            throw APIError.decoding(error, body: bodyText)
        }
    }

    private static func shouldRetryTransientHTTPStatus(_ code: Int) -> Bool {
        [502, 503, 504].contains(code)
    }

    private static func isIdempotentHTTPMethod(_ method: String) -> Bool {
        switch method.uppercased() {
        case "GET", "HEAD", "OPTIONS", "DELETE": return true
        default: return false
        }
    }

    func request<Response: Decodable>(
        _ method: String,
        path: String,
        queryItems: [URLQueryItem] = [],
        headers: [String: String] = [:]
    ) async throws -> Response {
        return try await request(method, path: path, queryItems: queryItems, body: Optional<EmptyBody>.none, headers: headers)
    }

    /// Multipart upload (e.g. `POST /students/{id}/documents`).
    func uploadMultipart<Response: Decodable>(
        path: String,
        queryItems: [URLQueryItem] = [],
        fileData: Data,
        fileName: String,
        mimeType: String,
        fileFieldName: String = "file",
        headers: [String: String] = [:]
    ) async throws -> Response {
        let boundary = "Boundary-\(UUID().uuidString)"
        let url = buildURL(path: path, queryItems: queryItems)

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        for (k, v) in mergedHeaders(with: headers) {
            req.setValue(v, forHTTPHeaderField: k)
        }

        var body = Data()
        body.append("--\(boundary)\r\n")
        body.append("Content-Disposition: form-data; name=\"\(fileFieldName)\"; filename=\"\(fileName)\"\r\n")
        body.append("Content-Type: \(mimeType)\r\n\r\n")
        body.append(fileData)
        body.append("\r\n")
        body.append("--\(boundary)--\r\n")
        req.httpBody = body

        apiDebugLog("→ POST (multipart) \(url.absoluteString)")

        do {
            let (data, resp) = try await session.data(for: req)
            guard let http = resp as? HTTPURLResponse else { throw APIError.unknown }

            if !(200...299).contains(http.statusCode) {
                let payload = try? jsonDecoder.decode(APIErrorPayload.self, from: data)
                let text = String(data: data, encoding: .utf8)
                if http.statusCode == 401, headers.keys.contains(where: { $0.lowercased() == "authorization" }) {
                    if let refreshed = await APISession.shared.refreshAccessToken() {
                        var retryHeaders = headers
                        retryHeaders["Authorization"] = "Bearer \(refreshed)"
                        return try await uploadMultipart(
                            path: path,
                            queryItems: queryItems,
                            fileData: fileData,
                            fileName: fileName,
                            mimeType: mimeType,
                            fileFieldName: fileFieldName,
                            headers: retryHeaders
                        )
                    }
                    await APISession.shared.handleUnauthorized()
                }
                throw APIError.server(statusCode: http.statusCode, payload: payload, body: text)
            }

            return try jsonDecoder.decode(Response.self, from: data)
        } catch let e as APIError {
            throw e
        } catch let e as URLError {
            throw APIError.transport(e)
        }
    }
}

private extension Data {
    mutating func append(_ string: String) {
        if let d = string.data(using: .utf8) {
            append(d)
        }
    }
}

