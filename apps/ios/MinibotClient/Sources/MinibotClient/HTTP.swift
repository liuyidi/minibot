import Foundation

public struct ApiError: Error, Sendable, Equatable {
    public let status: Int
    public let message: String
    public let code: String?

    public init(status: Int, message: String, code: String? = nil) {
        self.status = status
        self.message = message
        self.code = code
    }
}

extension ApiError: LocalizedError {
    public var errorDescription: String? {
        if let detail = Self.parseDetail(message) {
            if status == 401 {
                return "Unauthorized (\(detail)). Set Gateway secret or mini-auth Access Token in Settings, then Reconnect."
            }
            return detail
        }
        return message
    }

    /// Prefer FastAPI `{"detail":"..."}` body over raw JSON string.
    public static func parseDetail(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"),
              let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        if let detail = obj["detail"] as? String { return detail }
        return nil
    }

    public static func fromHTTP(status: Int, body: Data) -> ApiError {
        let text = String(data: body, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let detail = parseDetail(text)
        return ApiError(status: status, message: detail ?? (text.isEmpty ? "HTTP \(status)" : text))
    }
}

public enum HTTP {
    public static let defaultTimeoutMs: Int = 20_000

    public static func fetch(
        _ request: URLRequest,
        session: URLSession = .shared,
        timeoutMs: Int = defaultTimeoutMs
    ) async throws -> (Data, HTTPURLResponse) {
        var req = request
        if timeoutMs > 0 {
            req.timeoutInterval = TimeInterval(timeoutMs) / 1000.0
        }
        let (data, response) = try await session.data(for: req)
        guard let http = response as? HTTPURLResponse else {
            throw ApiError(status: 0, message: "Invalid response")
        }
        return (data, http)
    }

    public static func requestJSON<T: Decodable>(
        _ type: T.Type,
        url: URL,
        method: String = "GET",
        headers: [String: String] = [:],
        body: Data? = nil,
        session: URLSession = .shared,
        timeoutMs: Int = defaultTimeoutMs,
        decoder: JSONDecoder = JSONDecoder()
    ) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = method
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = body
        let (data, http) = try await fetch(request, session: session, timeoutMs: timeoutMs)
        guard (200 ..< 300).contains(http.statusCode) else {
            throw ApiError.fromHTTP(status: http.statusCode, body: data)
        }
        if let contentType = http.value(forHTTPHeaderField: "Content-Type")?.lowercased(),
           !contentType.contains("application/json"),
           !data.isEmpty
        {
            let text = String(data: data, encoding: .utf8) ?? ""
            if text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().hasPrefix("<!doctype") {
                throw ApiError(
                    status: http.statusCode,
                    message: "Gateway returned HTML instead of JSON. Is baseUrl pointing at minibot?"
                )
            }
            throw ApiError(status: http.statusCode, message: "Gateway returned a non-JSON response.")
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ApiError(status: http.statusCode, message: "JSON decode failed: \(error.localizedDescription)")
        }
    }
}

public enum SessionKey {
    public static func normalize(_ idOrKey: String) -> String {
        let raw = idOrKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return raw }
        return raw.contains(":") ? raw : "websocket:\(raw)"
    }

    public static func bareId(_ idOrKey: String) -> String {
        let key = normalize(idOrKey)
        if let idx = key.firstIndex(of: ":") {
            return String(key[key.index(after: idx)...])
        }
        return key
    }
}

public enum URLHelpers {
    public static func trimTrailingSlash(_ url: String) -> String {
        var s = url.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }

    /// Resolve a thread media URL that may be absolute, `data:`, or `/api/media/...`.
    public static func resolveMediaURL(_ raw: String?, baseURL: String) -> URL? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if raw.hasPrefix("data:") || raw.hasPrefix("http://") || raw.hasPrefix("https://") {
            return URL(string: raw)
        }
        let base = trimTrailingSlash(baseURL)
        if raw.hasPrefix("/") {
            return URL(string: base + raw)
        }
        return URL(string: base + "/" + raw)
    }
}
