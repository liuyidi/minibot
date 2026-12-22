package me.liuyidi.minibot.client

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient

data class CreateClientOptions(
    val baseUrl: String,
    val getSecret: (suspend () -> String?)? = null,
    val getAccessToken: (suspend () -> String?)? = null,
    val httpClient: OkHttpClient = Http.defaultClient(),
    val debug: Boolean = false,
    val reconnect: Boolean = true,
)

class MinibotClient(private val options: CreateClientOptions) {
    val baseUrl: String = UrlHelpers.trimTrailingSlash(options.baseUrl).also {
        require(it.isNotEmpty()) { "createClient: baseUrl is required" }
    }

    @Volatile
    var bootstrapInfo: BootstrapResponse? = null
        private set

    private val tokenBox = TokenBox()
    private val lock = Any()
    private var wsClient: MinibotWsClient? = null

    val sessions = SessionsApi(
        getBaseUrl = { baseUrl },
        getToken = { tokenBox.token },
        client = options.httpClient,
    )

    val token: String?
        get() = tokenBox.token.takeIf { it.isNotEmpty() }

    val ws: MinibotWsClient
        get() = ensureWs()

    suspend fun bootstrap(): BootstrapResponse = withContext(Dispatchers.IO) {
        val secret = options.getSecret?.invoke().orEmpty()
        val accessToken = if (secret.isEmpty()) options.getAccessToken?.invoke().orEmpty() else ""
        val info = Bootstrap.fetch(
            baseUrl = baseUrl,
            secret = secret.takeIf { it.isNotEmpty() },
            accessToken = accessToken.takeIf { it.isNotEmpty() },
            client = options.httpClient,
        )
        val wsUrl = Bootstrap.resolveWsUrl(
            baseUrl = baseUrl,
            token = info.token,
            wsPath = info.wsPath,
            wsUrl = info.wsUrl,
        )
        tokenBox.token = info.token
        val existing: MinibotWsClient?
        synchronized(lock) {
            bootstrapInfo = info
            existing = wsClient
            if (wsClient == null) {
                wsClient = MinibotWsClient(
                    url = wsUrl,
                    reconnect = options.reconnect,
                    debug = options.debug,
                )
            }
        }
        if (existing != null) {
            existing.updateUrl(wsUrl)
        } else {
            ws.setOnReauth {
                runCatching {
                    val again = bootstrap()
                    Bootstrap.resolveWsUrl(
                        baseUrl = baseUrl,
                        token = again.token,
                        wsPath = again.wsPath,
                        wsUrl = again.wsUrl,
                    )
                }.getOrNull()
            }
        }
        info
    }

    fun ensureWs(): MinibotWsClient {
        synchronized(lock) {
            wsClient?.let { return it }
            val token = token
            val info = bootstrapInfo
            require(token != null && info != null) { "Call bootstrap() before using client.ws" }
            val wsUrl = Bootstrap.resolveWsUrl(
                baseUrl = baseUrl,
                token = token,
                wsPath = info.wsPath,
                wsUrl = info.wsUrl,
            )
            val client = MinibotWsClient(
                url = wsUrl,
                reconnect = options.reconnect,
                debug = options.debug,
            )
            wsClient = client
            return client
        }
    }

    suspend fun health(): HealthResponse = withContext(Dispatchers.IO) {
        Bootstrap.health(baseUrl, options.httpClient)
    }
}

fun createClient(options: CreateClientOptions): MinibotClient = MinibotClient(options)
