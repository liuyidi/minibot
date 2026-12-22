package me.liuyidi.minibot.app.services

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import me.liuyidi.minibot.client.ApiError
import me.liuyidi.minibot.client.ConnectionStatus
import me.liuyidi.minibot.client.CreateClientOptions
import me.liuyidi.minibot.client.MinibotClient
import me.liuyidi.minibot.client.MinibotWsClient
import me.liuyidi.minibot.client.SessionSummary
import me.liuyidi.minibot.client.createClient
import java.net.URI

class AppModel(val preferences: PreferencesStore) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    private val _client = MutableStateFlow<MinibotClient?>(null)
    private val _connectionStatus = MutableStateFlow(ConnectionStatus.IDLE)
    private val _sessions = MutableStateFlow<List<SessionSummary>>(emptyList())
    private val _bootstrapped = MutableStateFlow(false)
    private val _lastError = MutableStateFlow<String?>(null)
    private val _isBusy = MutableStateFlow(false)
    private val _showAttachmentsPreview = MutableStateFlow(false)

    val client: StateFlow<MinibotClient?> = _client.asStateFlow()
    val connectionStatus: StateFlow<ConnectionStatus> = _connectionStatus.asStateFlow()
    val sessions: StateFlow<List<SessionSummary>> = _sessions.asStateFlow()
    val bootstrapped: StateFlow<Boolean> = _bootstrapped.asStateFlow()
    val lastError: StateFlow<String?> = _lastError.asStateFlow()
    val isBusy: StateFlow<Boolean> = _isBusy.asStateFlow()
    val showAttachmentsPreview: StateFlow<Boolean> = _showAttachmentsPreview.asStateFlow()

    private var statusUnsub: MinibotWsClient.Unsubscribe? = null

    val needsLogin: Boolean get() = preferences.needsLogin

    fun setShowAttachmentsPreview(show: Boolean) {
        _showAttachmentsPreview.value = show
    }

    fun setLastError(message: String?) {
        _lastError.value = message
    }

    fun rebuildClient() {
        statusUnsub?.invoke()
        statusUnsub = null
        _bootstrapped.value = false
        _connectionStatus.value = ConnectionStatus.IDLE
        val prefs = preferences
        _client.value = createClient(
            CreateClientOptions(
                baseUrl = prefs.baseUrlValue,
                getSecret = {
                    prefs.gatewaySecretValue.takeIf { it.isNotEmpty() }
                },
                getAccessToken = { validAccessToken() },
                debug = false,
                reconnect = true,
            ),
        )
    }

    suspend fun applyAuthResponse(response: MiniAuthClient.AuthResponse, asGuest: Boolean = false) {
        preferences.applyAuthSession(
            user = response.user,
            accessToken = response.tokens.accessToken,
            refreshToken = response.tokens.refreshToken,
            expiresIn = response.tokens.expiresIn,
            asGuest = asGuest,
        )
        rebuildClient()
        ensureReady()
    }

    suspend fun logout() {
        val refresh = preferences.refreshTokenValue
        val authBase = preferences.authBaseUrlValue
        if (refresh.isNotEmpty()) {
            runCatching { MiniAuthClient.logout(authBase, refresh) }
        }
        preferences.clearAuth()
        rebuildClient()
        _sessions.value = emptyList()
        _lastError.value = null
    }

    suspend fun validAccessToken(): String? {
        if (preferences.gatewaySecretValue.isNotEmpty()) return null
        var token = preferences.accessTokenValue
        if (token.isEmpty()) return null
        if (preferences.isAccessTokenExpired && preferences.refreshTokenValue.isNotEmpty()) {
            try {
                val tokens = MiniAuthClient.refresh(
                    preferences.authBaseUrlValue,
                    preferences.refreshTokenValue,
                )
                preferences.accessTokenValue = tokens.accessToken
                preferences.refreshTokenValue = tokens.refreshToken
                preferences.tokenExpiresAtValue =
                    System.currentTimeMillis().toDouble() + tokens.expiresIn * 1000.0
                token = tokens.accessToken
            } catch (_: Exception) {
                preferences.clearAuth()
                return null
            }
        }
        return token
    }

    suspend fun ensureReady() {
        if (preferences.needsLogin) {
            _bootstrapped.value = false
            _lastError.value = null
            return
        }
        if (_client.value == null) rebuildClient()
        val client = _client.value ?: return
        _isBusy.value = true
        _lastError.value = null
        try {
            withContext(Dispatchers.IO) {
                client.health()
                client.bootstrap()
            }
            _bootstrapped.value = true
            val ws = client.ensureWs()
            statusUnsub?.invoke()
            statusUnsub = ws.onStatus { status ->
                scope.launch { _connectionStatus.value = status }
            }
            ws.connect()
            refreshSessions()
        } catch (e: Exception) {
            _lastError.value = describeConnectionError(e, preferences.baseUrlValue)
            _bootstrapped.value = false
        } finally {
            _isBusy.value = false
        }
    }

    suspend fun refreshSessions() {
        val client = _client.value ?: return
        _sessions.value = withContext(Dispatchers.IO) { client.sessions.list() }
    }

    suspend fun createSession(title: String = ""): SessionSummary {
        val client = _client.value ?: throw ApiError(0, "No client")
        val created = withContext(Dispatchers.IO) { client.sessions.create(title) }
        refreshSessions()
        return created
    }

    suspend fun deleteSession(session: SessionSummary) {
        val client = _client.value ?: return
        withContext(Dispatchers.IO) { client.sessions.delete(session.key) }
        refreshSessions()
    }

    private fun describeConnectionError(error: Exception, baseUrl: String): String {
        if (error is ApiError) {
            val detail = ApiError.parseDetail(error.message) ?: error.message
            if (error.status == 401) {
                return "Unauthorized ($detail). Set Gateway secret or mini-auth Access Token in Settings, then Reconnect."
            }
            return detail
        }
        val uri = runCatching { URI(baseUrl) }.getOrNull()
        val host = uri?.host ?: baseUrl
        val port = uri?.port ?: -1
        // Emulator reverse-proxy ports (18767/18768) are not a local minibot process.
        val isDevLocal =
            (host == "127.0.0.1" || host == "localhost" || host == "::1" || host == "10.0.2.2") &&
                (port == -1 || port == 8766 || port == 80)
        return if (isDevLocal) {
            "无法连接本地 Gateway（$baseUrl）。请先启动 minibot，或在「服务器」改成 https://bot.liuyidi.me。"
        } else {
            "无法连接 Gateway（$baseUrl）。若走模拟器反代，请先运行 apps/android/scripts/emu-auth-via-host.sh。"
        }
    }
}
