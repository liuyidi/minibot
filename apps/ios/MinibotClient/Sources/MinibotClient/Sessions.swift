import Foundation

public final class SessionsAPI: @unchecked Sendable {
    private let getBaseUrl: @Sendable () -> String
    private let getToken: @Sendable () -> String
    private let session: URLSession

    public init(
        getBaseUrl: @escaping @Sendable () -> String,
        getToken: @escaping @Sendable () -> String,
        session: URLSession = .shared
    ) {
        self.getBaseUrl = getBaseUrl
        self.getToken = getToken
        self.session = session
    }

    private func base() -> String {
        URLHelpers.trimTrailingSlash(getBaseUrl())
    }

    private func token() throws -> String {
        let t = getToken()
        if t.isEmpty {
            throw ApiError(status: 401, message: "Not bootstrapped: call client.bootstrap() first")
        }
        return t
    }

    private func authHeaders() throws -> [String: String] {
        ["Authorization": "Bearer \(try token())"]
    }

    public func list() async throws -> [SessionSummary] {
        guard let url = URL(string: "\(base())/api/sessions") else {
            throw ApiError(status: 0, message: "Invalid URL")
        }
        let body = try await HTTP.requestJSON(
            SessionsListResponse.self,
            url: url,
            headers: try authHeaders(),
            session: session
        )
        return body.sessions.map { row in
            let id = row.id ?? (row.key.map(SessionKey.bareId) ?? "")
            let key = SessionKey.normalize(row.key ?? id)
            return SessionSummary(
                id: id,
                key: key,
                title: row.title ?? "",
                preview: row.preview ?? "",
                workspacePath: row.workspacePath,
                createdAt: row.createdAt,
                updatedAt: row.updatedAt
            )
        }
    }

    public func create(title: String = "", workspacePath: String? = nil) async throws -> SessionSummary {
        guard let url = URL(string: "\(base())/api/sessions") else {
            throw ApiError(status: 0, message: "Invalid URL")
        }
        struct Body: Encodable {
            let title: String
            let workspace_path: String?
        }
        let data = try JSONEncoder().encode(Body(title: title, workspace_path: workspacePath))
        var headers = try authHeaders()
        headers["Content-Type"] = "application/json"
        let row = try await HTTP.requestJSON(
            SessionRow.self,
            url: url,
            method: "POST",
            headers: headers,
            body: data,
            session: session
        )
        let id = row.id ?? ""
        return SessionSummary(
            id: id,
            key: SessionKey.normalize(row.key ?? id),
            title: row.title ?? "",
            preview: row.preview ?? "",
            workspacePath: row.workspacePath,
            createdAt: row.createdAt,
            updatedAt: row.updatedAt
        )
    }

    public func getThread(_ idOrKey: String) async throws -> WebuiThreadPayload? {
        let key = SessionKey.normalize(idOrKey)
        guard let encoded = key.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(base())/api/sessions/\(encoded)/webui-thread")
        else {
            throw ApiError(status: 0, message: "Invalid session key")
        }
        var request = URLRequest(url: url)
        for (k, v) in try authHeaders() {
            request.setValue(v, forHTTPHeaderField: k)
        }
        let (data, http) = try await HTTP.fetch(request, session: session)
        if http.statusCode == 404 { return nil }
        guard (200 ..< 300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw ApiError(status: http.statusCode, message: text.isEmpty ? "HTTP \(http.statusCode)" : text)
        }
        return try JSONDecoder().decode(WebuiThreadPayload.self, from: data)
    }

    public func delete(_ idOrKey: String) async throws {
        let key = SessionKey.normalize(idOrKey)
        guard let encoded = key.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(base())/api/sessions/\(encoded)/delete")
        else {
            throw ApiError(status: 0, message: "Invalid session key")
        }
        var request = URLRequest(url: url)
        for (k, v) in try authHeaders() {
            request.setValue(v, forHTTPHeaderField: k)
        }
        let (data, http) = try await HTTP.fetch(request, session: session)
        guard (200 ..< 300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw ApiError(status: http.statusCode, message: text.isEmpty ? "HTTP \(http.statusCode)" : text)
        }
    }
}

private struct SessionsListResponse: Decodable {
    let sessions: [SessionRow]
}

private struct SessionRow: Decodable {
    let id: String?
    let key: String?
    let title: String?
    let preview: String?
    let workspacePath: String?
    let createdAt: String?
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, key, title, preview
        case workspacePath = "workspace_path"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
