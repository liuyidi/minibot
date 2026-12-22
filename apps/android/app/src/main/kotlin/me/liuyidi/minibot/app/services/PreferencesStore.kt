package me.liuyidi.minibot.app.services

import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import me.liuyidi.minibot.app.theme.ThemePack

class PreferencesStore(context: Context) {
    private val prefs: SharedPreferences =
        context.getSharedPreferences("minibot_prefs", Context.MODE_PRIVATE)
    private val secure = SecureStore(context)

    private val _baseUrl = MutableStateFlow(prefs.getString(KEY_BASE_URL, null) ?: PRODUCTION_GATEWAY_URL)
    private val _authBaseUrl = MutableStateFlow(prefs.getString(KEY_AUTH_BASE_URL, null) ?: MiniAuthClient.DEFAULT_BASE_URL)
    private val _gatewaySecret = MutableStateFlow(secure.get(KEY_SECRET).orEmpty())
    private val _accessToken = MutableStateFlow(secure.get(KEY_ACCESS_TOKEN).orEmpty())
    private val _refreshToken = MutableStateFlow(secure.get(KEY_REFRESH_TOKEN).orEmpty())
    private val _tokenExpiresAt = MutableStateFlow(prefs.getLong(KEY_TOKEN_EXPIRES_AT, 0L).toDouble())
    private val _authEmail = MutableStateFlow(prefs.getString(KEY_AUTH_EMAIL, null).orEmpty())
    private val _isGuest = MutableStateFlow(prefs.getBoolean(KEY_GUEST, false))
    private val _appearance = MutableStateFlow(prefs.getString(KEY_APPEARANCE, null) ?: "system")
    private val _themePack = MutableStateFlow(prefs.getString(KEY_THEME_PACK, null) ?: "brand")
    private val _language = MutableStateFlow(prefs.getString(KEY_LANGUAGE, null) ?: "zh")
    private val _nickname = MutableStateFlow(prefs.getString(KEY_NICKNAME, null).orEmpty())
    private val _bio = MutableStateFlow(prefs.getString(KEY_BIO, null).orEmpty())

    val baseUrl: StateFlow<String> = _baseUrl.asStateFlow()
    val authBaseUrl: StateFlow<String> = _authBaseUrl.asStateFlow()
    val gatewaySecret: StateFlow<String> = _gatewaySecret.asStateFlow()
    val accessToken: StateFlow<String> = _accessToken.asStateFlow()
    val refreshToken: StateFlow<String> = _refreshToken.asStateFlow()
    val tokenExpiresAt: StateFlow<Double> = _tokenExpiresAt.asStateFlow()
    val authEmail: StateFlow<String> = _authEmail.asStateFlow()
    val isGuest: StateFlow<Boolean> = _isGuest.asStateFlow()
    val appearance: StateFlow<String> = _appearance.asStateFlow()
    val themePack: StateFlow<String> = _themePack.asStateFlow()
    val language: StateFlow<String> = _language.asStateFlow()
    val nickname: StateFlow<String> = _nickname.asStateFlow()
    val bio: StateFlow<String> = _bio.asStateFlow()

    var baseUrlValue: String
        get() = _baseUrl.value
        set(value) {
            _baseUrl.value = value
            prefs.edit().putString(KEY_BASE_URL, value).apply()
        }

    var authBaseUrlValue: String
        get() = _authBaseUrl.value
        set(value) {
            _authBaseUrl.value = value
            prefs.edit().putString(KEY_AUTH_BASE_URL, value).apply()
        }

    var gatewaySecretValue: String
        get() = _gatewaySecret.value
        set(value) {
            _gatewaySecret.value = value
            secure.set(KEY_SECRET, value)
        }

    var accessTokenValue: String
        get() = _accessToken.value
        set(value) {
            _accessToken.value = value
            secure.set(KEY_ACCESS_TOKEN, value)
        }

    var refreshTokenValue: String
        get() = _refreshToken.value
        set(value) {
            _refreshToken.value = value
            secure.set(KEY_REFRESH_TOKEN, value)
        }

    var tokenExpiresAtValue: Double
        get() = _tokenExpiresAt.value
        set(value) {
            _tokenExpiresAt.value = value
            prefs.edit().putLong(KEY_TOKEN_EXPIRES_AT, value.toLong()).apply()
        }

    var authEmailValue: String
        get() = _authEmail.value
        set(value) {
            _authEmail.value = value
            prefs.edit().putString(KEY_AUTH_EMAIL, value).apply()
        }

    var isGuestValue: Boolean
        get() = _isGuest.value
        set(value) {
            _isGuest.value = value
            prefs.edit().putBoolean(KEY_GUEST, value).apply()
        }

    var appearanceValue: String
        get() = _appearance.value
        set(value) {
            _appearance.value = value
            prefs.edit().putString(KEY_APPEARANCE, value).apply()
        }

    var themePackValue: String
        get() = _themePack.value
        set(value) {
            _themePack.value = value
            prefs.edit().putString(KEY_THEME_PACK, value).apply()
        }

    var languageValue: String
        get() = _language.value
        set(value) {
            _language.value = value
            prefs.edit().putString(KEY_LANGUAGE, value).apply()
        }

    var nicknameValue: String
        get() = _nickname.value
        set(value) {
            _nickname.value = value
            prefs.edit().putString(KEY_NICKNAME, value).apply()
        }

    var bioValue: String
        get() = _bio.value
        set(value) {
            _bio.value = value
            prefs.edit().putString(KEY_BIO, value).apply()
        }

    val isZh: Boolean get() = languageValue != "en"
    val themePackId: ThemePack get() = ThemePack.fromId(themePackValue)

    val appearanceLabel: String
        get() = when (appearanceValue) {
            "light" -> if (isZh) "浅色" else "Light"
            "dark" -> if (isZh) "深色" else "Dark"
            else -> if (isZh) "跟随系统" else "System"
        }

    val languageLabel: String get() = if (isZh) "简体中文" else "English"
    val themePackLabel: String get() = if (isZh) themePackId.displayNameZh else themePackId.displayNameEn

    val displayName: String
        get() {
            val n = nicknameValue.trim()
            return if (n.isEmpty()) (if (isZh) "Minibot 用户" else "Minibot User") else n
        }

    val profileInitial: String get() = displayName.take(1).uppercase()

    val displayBio: String
        get() {
            val b = bioValue.trim()
            if (b.isNotEmpty()) return b
            if (accessTokenValue.isNotEmpty()) return if (isZh) "已登录" else "Signed in"
            return if (isZh) "点按编辑个人资料" else "Tap to edit profile"
        }

    val accountHubValue: String
        get() {
            if (accessTokenValue.isEmpty()) return if (isZh) "未绑定" else "Unbound"
            val email = authEmailValue.trim()
            if (email.isNotEmpty()) return email
            if (isGuestValue) return if (isZh) "Demo 访客" else "Demo guest"
            val token = accessTokenValue
            if (token.length <= 10) return token
            return token.take(6) + "…" + token.takeLast(4)
        }

    val needsLogin: Boolean
        get() = accessTokenValue.isEmpty() && gatewaySecretValue.isEmpty()

    val isAccessTokenExpired: Boolean
        get() {
            if (tokenExpiresAtValue <= 0) return false
            return System.currentTimeMillis() >= tokenExpiresAtValue - 60_000
        }

    /**
     * True for a *dev* loopback Gateway (canonical :8766), not adb-reverse proxy ports
     * like 127.0.0.1:18768 used when emulator NAT is broken by host VPN/TUN.
     */
    val isLocalGateway: Boolean
        get() {
            val uri = Uri.parse(baseUrlValue)
            val host = (uri.host ?: baseUrlValue).lowercase()
            val loopback =
                host == "127.0.0.1" || host == "localhost" || host == "::1" || host == "10.0.2.2"
            if (!loopback) return false
            val port = uri.port
            return port == -1 || port == 8766 || port == 80
        }

    fun applyAuthSession(
        user: MiniAuthClient.AuthUser,
        accessToken: String,
        refreshToken: String,
        expiresIn: Int,
        asGuest: Boolean = false,
    ) {
        accessTokenValue = accessToken
        refreshTokenValue = refreshToken
        tokenExpiresAtValue = System.currentTimeMillis().toDouble() + expiresIn * 1000.0
        authEmailValue = user.email
        isGuestValue = asGuest
        val nick = user.nickname.trim()
        if (nick.isNotEmpty()) nicknameValue = nick
        user.bio?.trim()?.takeIf { it.isNotEmpty() }?.let { bioValue = it }
        // Cloud IdP tokens are useless against a stopped local :8766 gateway.
        // Keep intentional emulator reverse-proxy URLs (e.g. 127.0.0.1:18768).
        if (isLocalGateway) baseUrlValue = PRODUCTION_GATEWAY_URL
    }

    fun clearAuth() {
        accessTokenValue = ""
        refreshTokenValue = ""
        tokenExpiresAtValue = 0.0
        authEmailValue = ""
        isGuestValue = false
        gatewaySecretValue = ""
    }

    companion object {
        const val PRODUCTION_GATEWAY_URL = "https://bot.liuyidi.me"
        private const val KEY_BASE_URL = "minibot.baseUrl"
        private const val KEY_AUTH_BASE_URL = "minibot.authBaseUrl"
        private const val KEY_SECRET = "minibot.gatewaySecret"
        private const val KEY_ACCESS_TOKEN = "minibot.accessToken"
        private const val KEY_REFRESH_TOKEN = "minibot.refreshToken"
        private const val KEY_TOKEN_EXPIRES_AT = "minibot.tokenExpiresAt"
        private const val KEY_AUTH_EMAIL = "minibot.authEmail"
        private const val KEY_GUEST = "minibot.guestMode"
        private const val KEY_APPEARANCE = "minibot.appearance"
        private const val KEY_THEME_PACK = "minibot.themePack"
        private const val KEY_LANGUAGE = "minibot.language"
        private const val KEY_NICKNAME = "minibot.nickname"
        private const val KEY_BIO = "minibot.bio"
    }
}
