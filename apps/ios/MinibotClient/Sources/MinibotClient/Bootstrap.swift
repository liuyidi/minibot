import Foundation

public enum Bootstrap {
    /// GET `/webui/bootstrap` — returns short-lived API/WS token.
    public static func fetch(
        baseUrl: String,
        secret: String? = nil,
        accessToken: String? = nil,
        session: URLSession = .shared,
        timeoutMs: Int = HTTP.defaultTimeoutMs
    ) async throws -> BootstrapResponse {
        let base = URLHelpers.trimTrailingSlash(baseUrl)
        guard let url = URL(string: "\(base)/webui/bootstrap") else {
            throw ApiError(status: 0, message: "Invalid baseUrl")
        }
        var headers: [String: String] = [:]
        if let secret, !secret.isEmpty {
            headers["X-Minibot-Auth"] = secret
        } else if let accessToken, !accessToken.isEmpty {
            headers["Authorization"] = "Bearer \(accessToken)"
        }
        let info = try await HTTP.requestJSON(
            BootstrapResponse.self,
            url: url,
            headers: headers,
            session: session,
            timeoutMs: timeoutMs
        )
        guard !info.token.isEmpty, !info.wsPath.isEmpty else {
            throw ApiError(status: 0, message: "bootstrap response missing token or ws_path")
        }
        return info
    }

    /// Build absolute `ws(s)://` URL including `?token=`.
    public static func resolveWsUrl(
        baseUrl: String,
        token: String,
        wsPath: String,
        wsUrl: String? = nil
    ) -> String {
        let query = "token=\(token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? token)"
        let path: String
        if wsPath.hasPrefix("/") {
            path = wsPath
        } else if wsPath.isEmpty {
            path = "/ws"
        } else {
            path = "/\(wsPath)"
        }

        if let wsUrl, wsUrl.range(of: #"^(wss?|minibot-host)://"#, options: [.regularExpression, .caseInsensitive]) != nil {
            let join = wsUrl.contains("?") ? "&" : "?"
            return "\(wsUrl)\(join)\(query)"
        }

        let base = URLHelpers.trimTrailingSlash(baseUrl)
        if base.lowercased().hasPrefix("http://") || base.lowercased().hasPrefix("https://") {
            let wsBase: String
            if base.lowercased().hasPrefix("https://") {
                wsBase = "wss://" + base.dropFirst("https://".count)
            } else {
                wsBase = "ws://" + base.dropFirst("http://".count)
            }
            return "\(wsBase)\(path)?\(query)"
        }
        return "ws://127.0.0.1:8766\(path)?\(query)"
    }

    public static func health(
        baseUrl: String,
        session: URLSession = .shared
    ) async throws -> HealthResponse {
        let base = URLHelpers.trimTrailingSlash(baseUrl)
        guard let url = URL(string: "\(base)/health") else {
            throw ApiError(status: 0, message: "Invalid baseUrl")
        }
        return try await HTTP.requestJSON(HealthResponse.self, url: url, session: session, timeoutMs: 10_000)
    }
}
