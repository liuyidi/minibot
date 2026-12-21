import Foundation
import Security
import SwiftUI

@MainActor
final class PreferencesStore: ObservableObject {
    private static let baseUrlKey = "minibot.baseUrl"
    private static let authBaseUrlKey = "minibot.authBaseUrl"
    private static let secretKey = "minibot.gatewaySecret"
    private static let accessTokenKey = "minibot.accessToken"
    private static let refreshTokenKey = "minibot.refreshToken"
    private static let tokenExpiresAtKey = "minibot.tokenExpiresAt"
    private static let authEmailKey = "minibot.authEmail"
    private static let guestModeKey = "minibot.guestMode"
    private static let appearanceKey = "minibot.appearance"
    private static let themePackKey = "minibot.themePack"
    private static let languageKey = "minibot.language"
    private static let nicknameKey = "minibot.nickname"
    private static let bioKey = "minibot.bio"

    @Published var baseUrl: String {
        didSet { UserDefaults.standard.set(baseUrl, forKey: Self.baseUrlKey) }
    }

    /// mini-auth IdP origin (email OTP / demo / refresh).
    @Published var authBaseUrl: String {
        didSet { UserDefaults.standard.set(authBaseUrl, forKey: Self.authBaseUrlKey) }
    }

    @Published var gatewaySecret: String {
        didSet { KeychainStore.set(gatewaySecret, forKey: Self.secretKey) }
    }

    @Published var accessToken: String {
        didSet { KeychainStore.set(accessToken, forKey: Self.accessTokenKey) }
    }

    @Published var refreshToken: String {
        didSet { KeychainStore.set(refreshToken, forKey: Self.refreshTokenKey) }
    }

    /// Epoch millis when access token expires.
    @Published var tokenExpiresAt: Double {
        didSet { UserDefaults.standard.set(tokenExpiresAt, forKey: Self.tokenExpiresAtKey) }
    }

    @Published var authEmail: String {
        didSet { UserDefaults.standard.set(authEmail, forKey: Self.authEmailKey) }
    }

    @Published var isGuest: Bool {
        didSet { UserDefaults.standard.set(isGuest, forKey: Self.guestModeKey) }
    }

    /// system | light | dark
    @Published var appearance: String {
        didSet { UserDefaults.standard.set(appearance, forKey: Self.appearanceKey) }
    }

    /// brand | claude | codex
    @Published var themePack: String {
        didSet { UserDefaults.standard.set(themePack, forKey: Self.themePackKey) }
    }

    /// zh | en
    @Published var language: String {
        didSet { UserDefaults.standard.set(language, forKey: Self.languageKey) }
    }

    @Published var nickname: String {
        didSet { UserDefaults.standard.set(nickname, forKey: Self.nicknameKey) }
    }

    @Published var bio: String {
        didSet { UserDefaults.standard.set(bio, forKey: Self.bioKey) }
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var themePackId: ThemePack {
        ThemePack(rawValue: themePack) ?? .brand
    }

    var isZh: Bool { language != "en" }

    var appearanceLabel: String {
        switch appearance {
        case "light": return isZh ? "浅色" : "Light"
        case "dark": return isZh ? "深色" : "Dark"
        default: return isZh ? "跟随系统" : "System"
        }
    }

    var languageLabel: String {
        isZh ? "简体中文" : "English"
    }

    var themePackLabel: String {
        isZh ? themePackId.displayNameZh : themePackId.displayNameEn
    }

    var profileInitial: String {
        let name = displayName
        return String(name.prefix(1)).uppercased()
    }

    var displayName: String {
        let n = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        return n.isEmpty ? (isZh ? "Minibot 用户" : "Minibot User") : n
    }

    var displayBio: String {
        let b = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        if !b.isEmpty { return b }
        if !accessToken.isEmpty { return isZh ? "已登录" : "Signed in" }
        return isZh ? "点按编辑个人资料" : "Tap to edit profile"
    }

    var accountHubValue: String {
        if accessToken.isEmpty {
            return isZh ? "未绑定" : "Unbound"
        }
        let email = authEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !email.isEmpty { return email }
        if isGuest { return isZh ? "Demo 访客" : "Demo guest" }
        let token = accessToken
        if token.count <= 10 { return token }
        return String(token.prefix(6)) + "…" + String(token.suffix(4))
    }

    /// Needs mini-auth login (or gateway secret) before cloud bootstrap.
    var needsLogin: Bool {
        accessToken.isEmpty && gatewaySecret.isEmpty
    }

    var isAccessTokenExpired: Bool {
        guard tokenExpiresAt > 0 else { return false }
        // Refresh 60s early.
        return Date().timeIntervalSince1970 * 1000 >= tokenExpiresAt - 60_000
    }

    static let productionGatewayUrl = "https://bot.liuyidi.me"

    /// True when Gateway points at this Mac / simulator loopback.
    var isLocalGateway: Bool {
        let host = (URL(string: baseUrl)?.host ?? baseUrl).lowercased()
        return host == "127.0.0.1" || host == "localhost" || host == "::1"
    }

    init() {
        let defaults = UserDefaults.standard
        // Cloud-first: mini-auth demo/login tokens are for bot.liuyidi.me.
        // Local gateway remains available via Server settings (http://127.0.0.1:8766).
        self.baseUrl = defaults.string(forKey: Self.baseUrlKey) ?? Self.productionGatewayUrl
        self.authBaseUrl = defaults.string(forKey: Self.authBaseUrlKey) ?? MiniAuthClient.defaultBaseUrl
        self.gatewaySecret = KeychainStore.get(Self.secretKey) ?? ""
        self.accessToken = KeychainStore.get(Self.accessTokenKey) ?? ""
        self.refreshToken = KeychainStore.get(Self.refreshTokenKey) ?? ""
        self.tokenExpiresAt = defaults.double(forKey: Self.tokenExpiresAtKey)
        self.authEmail = defaults.string(forKey: Self.authEmailKey) ?? ""
        self.isGuest = defaults.bool(forKey: Self.guestModeKey)
        self.appearance = defaults.string(forKey: Self.appearanceKey) ?? "system"
        self.themePack = defaults.string(forKey: Self.themePackKey) ?? "brand"
        self.language = defaults.string(forKey: Self.languageKey) ?? "zh"
        self.nickname = defaults.string(forKey: Self.nicknameKey) ?? ""
        self.bio = defaults.string(forKey: Self.bioKey) ?? ""
    }

    func applyAuthSession(
        user: MiniAuthClient.AuthUser,
        accessToken: String,
        refreshToken: String,
        expiresIn: Int,
        asGuest: Bool = false
    ) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.tokenExpiresAt = Date().timeIntervalSince1970 * 1000 + Double(expiresIn) * 1000
        self.authEmail = user.email
        self.isGuest = asGuest
        let nick = user.nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !nick.isEmpty { nickname = nick }
        if let bio = user.bio?.trimmingCharacters(in: .whitespacesAndNewlines), !bio.isEmpty {
            self.bio = bio
        }
        // Cloud IdP tokens are useless against a stopped local gateway.
        if isLocalGateway {
            baseUrl = Self.productionGatewayUrl
        }
    }

    func clearAuth() {
        accessToken = ""
        refreshToken = ""
        tokenExpiresAt = 0
        authEmail = ""
        isGuest = false
        gatewaySecret = ""
    }
}

enum KeychainStore {
    static func set(_ value: String, forKey key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(query as CFDictionary)
        guard !value.isEmpty else { return }
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
