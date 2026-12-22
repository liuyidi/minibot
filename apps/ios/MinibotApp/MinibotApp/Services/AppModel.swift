import Combine
import Foundation
import MinibotClient
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    /// Gallery sheet for AI Elements chatbot ports (`minibot://attachments-preview`).
    @Published var showAttachmentsPreview = false

    let preferences = PreferencesStore()
    private var cancellables = Set<AnyCancellable>()

    @Published var client: MinibotClient?
    @Published var connectionStatus: ConnectionStatus = .idle
    @Published var sessions: [SessionSummary] = []
    @Published var bootstrapped = false
    @Published var lastError: String?
    @Published var isBusy = false

    private var statusUnsub: MinibotWsClient.Unsubscribe?
    private var clientGeneration = 0

    init() {
        preferences.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        // `defaults write … AttachmentsPreviewOnLaunch -bool YES` or simctl launch env.
        if UserDefaults.standard.bool(forKey: "AttachmentsPreviewOnLaunch")
            || ProcessInfo.processInfo.environment["MINIBOT_ATTACHMENTS_PREVIEW"] == "1"
        {
            showAttachmentsPreview = true
            UserDefaults.standard.removeObject(forKey: "AttachmentsPreviewOnLaunch")
        }
    }

    func rebuildClient() {
        statusUnsub?()
        statusUnsub = nil
        bootstrapped = false
        connectionStatus = .idle
        clientGeneration += 1
        let prefs = preferences
        let c = createClient(
            CreateClientOptions(
                baseUrl: prefs.baseUrl,
                getSecret: {
                    let secret = await MainActor.run { prefs.gatewaySecret }
                    return secret.isEmpty ? nil : secret
                },
                getAccessToken: { [weak self] in
                    await self?.validAccessToken()
                },
                debug: false,
                reconnect: true
            )
        )
        client = c
    }

    var needsLogin: Bool { preferences.needsLogin }

    func applyAuthResponse(_ response: MiniAuthClient.AuthResponse, asGuest: Bool = false) async {
        preferences.applyAuthSession(
            user: response.user,
            accessToken: response.tokens.accessToken,
            refreshToken: response.tokens.refreshToken,
            expiresIn: response.tokens.expiresIn,
            asGuest: asGuest
        )
        rebuildClient()
        await ensureReady()
    }

    func logout() async {
        let refresh = preferences.refreshToken
        let authBase = preferences.authBaseUrl
        if !refresh.isEmpty {
            try? await MiniAuthClient.logout(baseUrl: authBase, refreshToken: refresh)
        }
        preferences.clearAuth()
        rebuildClient()
        sessions = []
        lastError = nil
    }

    /// Fresh Bearer for gateway bootstrap (refresh if near expiry).
    func validAccessToken() async -> String? {
        if !preferences.gatewaySecret.isEmpty { return nil }
        var token = preferences.accessToken
        guard !token.isEmpty else { return nil }
        if preferences.isAccessTokenExpired, !preferences.refreshToken.isEmpty {
            do {
                let tokens = try await MiniAuthClient.refresh(
                    baseUrl: preferences.authBaseUrl,
                    refreshToken: preferences.refreshToken
                )
                preferences.accessToken = tokens.accessToken
                preferences.refreshToken = tokens.refreshToken
                preferences.tokenExpiresAt =
                    Date().timeIntervalSince1970 * 1000 + Double(tokens.expiresIn) * 1000
                token = tokens.accessToken
            } catch {
                preferences.clearAuth()
                return nil
            }
        }
        return token
    }

    func ensureReady() async {
        if preferences.needsLogin {
            bootstrapped = false
            lastError = nil
            return
        }
        if client == nil { rebuildClient() }
        guard let client else { return }
        isBusy = true
        lastError = nil
        defer { isBusy = false }
        do {
            _ = try await client.health()
            _ = try await client.bootstrap()
            bootstrapped = true
            let ws = client.ensureWs()
            statusUnsub?()
            statusUnsub = ws.onStatus { [weak self] status in
                Task { @MainActor in
                    self?.connectionStatus = status
                }
            }
            ws.connect()
            try await refreshSessions()
        } catch {
            lastError = Self.describeConnectionError(error, baseUrl: preferences.baseUrl)
            bootstrapped = false
        }
    }

    private static func describeConnectionError(_ error: Error, baseUrl: String) -> String {
        if let api = error as? ApiError {
            return api.localizedDescription
        }
        let urlError = error as? URLError
        switch urlError?.code {
        case .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed, .timedOut, .networkConnectionLost, .notConnectedToInternet:
            let host = URL(string: baseUrl)?.host ?? baseUrl
            let isLocal = host == "127.0.0.1" || host == "localhost" || host == "::1"
            if isLocal {
                return "无法连接本地 Gateway（\(baseUrl)）。请先启动 minibot，或在「服务器」改成 https://bot.liuyidi.me。"
            }
            return "无法连接 Gateway（\(baseUrl)）。请检查网络后下拉刷新。"
        default:
            return error.localizedDescription
        }
    }

    func refreshSessions() async throws {
        guard let client else { return }
        sessions = try await client.sessions.list()
    }

    func createSession(title: String = "") async throws -> SessionSummary {
        guard let client else { throw ApiError(status: 0, message: "No client") }
        let created = try await client.sessions.create(title: title)
        try await refreshSessions()
        return created
    }

    func deleteSession(_ session: SessionSummary) async throws {
        guard let client else { return }
        try await client.sessions.delete(session.key)
        try await refreshSessions()
    }
}
