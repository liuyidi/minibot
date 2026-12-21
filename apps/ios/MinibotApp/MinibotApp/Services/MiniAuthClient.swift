import Foundation
import UIKit

/// mini-auth IdP client — mirrors `@mini-auth/auth-rn` email OTP + demo paths.
enum MiniAuthClient {
    static let defaultBaseUrl = "https://auth.liuyidi.me"

    struct AuthUser: Codable, Equatable, Sendable {
        var id: String
        var email: String
        var nickname: String
        var bio: String?
        var avatarUrl: String?
        var phone: String?

        enum CodingKeys: String, CodingKey {
            case id, email, nickname, bio, phone
            case avatarUrl = "avatar_url"
        }
    }

    struct TokenResponse: Codable, Equatable, Sendable {
        var accessToken: String
        var refreshToken: String
        var tokenType: String
        var expiresIn: Int

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case refreshToken = "refresh_token"
            case tokenType = "token_type"
            case expiresIn = "expires_in"
        }
    }

    struct AuthResponse: Codable, Equatable, Sendable {
        var user: AuthUser
        var tokens: TokenResponse
    }

    struct EmailCodeStartResult: Codable, Equatable, Sendable {
        var email: String
        var expiresIn: Int?
        var resendAfterSeconds: Int
        var debugCode: String?

        enum CodingKeys: String, CodingKey {
            case email
            case expiresIn = "expires_in"
            case resendAfterSeconds = "resend_after_seconds"
            case debugCode = "debug_code"
        }
    }

    struct AuthError: Error, LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func startEmailLogin(baseUrl: String, email: String) async throws -> EmailCodeStartResult {
        try await postJSON(
            baseUrl: baseUrl,
            path: "/api/v1/auth/email/start",
            body: ["email": email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()]
        )
    }

    static func verifyEmailLogin(
        baseUrl: String,
        email: String,
        code: String,
        username: String? = nil
    ) async throws -> AuthResponse {
        var body: [String: String] = [
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            "code": code.trimmingCharacters(in: .whitespacesAndNewlines),
        ]
        if let username, !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            body["nickname"] = username.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let response: AuthResponse = try await postJSON(baseUrl: baseUrl, path: "/api/v1/auth/email/verify", body: body)
        guard !response.tokens.accessToken.isEmpty, !response.tokens.refreshToken.isEmpty else {
            throw AuthError(message: "登录响应缺少 token")
        }
        return response
    }

    static func demoLogin(baseUrl: String) async throws -> AuthResponse {
        let response: AuthResponse = try await postJSON(
            baseUrl: baseUrl,
            path: "/api/v1/auth/demo-login",
            body: [
                "email": "demo@mini-auth.dev",
                "nickname": "demo",
            ]
        )
        guard !response.tokens.accessToken.isEmpty, !response.tokens.refreshToken.isEmpty else {
            throw AuthError(message: "Demo login response is missing tokens")
        }
        return response
    }

    static func refresh(baseUrl: String, refreshToken: String) async throws -> TokenResponse {
        try await postJSON(
            baseUrl: baseUrl,
            path: "/api/v1/auth/refresh",
            body: ["refresh_token": refreshToken]
        )
    }

    static func logout(baseUrl: String, refreshToken: String) async throws {
        try await postRaw(
            baseUrl: baseUrl,
            path: "/api/v1/auth/logout",
            body: ["refresh_token": refreshToken]
        )
    }

    // MARK: - HTTP

    private static func postJSON<T: Decodable>(
        baseUrl: String,
        path: String,
        body: [String: String]
    ) async throws -> T {
        let data = try await postRaw(baseUrl: baseUrl, path: path, body: body)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw AuthError(message: "无法解析响应")
        }
    }

    @discardableResult
    private static func postRaw(
        baseUrl: String,
        path: String,
        body: [String: String]
    ) async throws -> Data {
        let base = baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)\(path)") else {
            throw AuthError(message: "Invalid auth base URL")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(deviceLabel(), forHTTPHeaderField: "X-Device-Label")
        request.timeoutInterval = 20
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if !(200 ..< 300).contains(status) {
            throw AuthError(message: parseDetail(data) ?? "请求失败 (\(status))")
        }
        return data
    }

    private static func parseDetail(_ data: Data) -> String? {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)
        }
        if let detail = obj["detail"] as? String { return detail }
        return nil
    }

    private static func deviceLabel() -> String {
        let name = UIDevice.current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return String(name.prefix(255)) }
        return UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
    }
}
