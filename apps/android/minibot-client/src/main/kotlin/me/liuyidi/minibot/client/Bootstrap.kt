package me.liuyidi.minibot.client

import okhttp3.OkHttpClient
import java.net.URLEncoder

object Bootstrap {
    /** GET `/webui/bootstrap` — returns short-lived API/WS token. */
    fun fetch(
        baseUrl: String,
        secret: String? = null,
        accessToken: String? = null,
        client: OkHttpClient = Http.defaultClient(),
    ): BootstrapResponse {
        val base = UrlHelpers.trimTrailingSlash(baseUrl)
        val url = "$base/webui/bootstrap"
        val headers = linkedMapOf<String, String>().apply {
            if (!secret.isNullOrEmpty()) {
                put("X-Minibot-Auth", secret)
            } else if (!accessToken.isNullOrEmpty()) {
                put("Authorization", "Bearer $accessToken")
            }
        }
        val info = Http.requestJson<BootstrapResponse>(client, url, headers = headers)
        if (info.token.isEmpty() || info.wsPath.isEmpty()) {
            throw ApiError(0, "bootstrap response missing token or ws_path")
        }
        return info
    }

    /** Build absolute `ws(s)://` URL including `?token=`. */
    fun resolveWsUrl(
        baseUrl: String,
        token: String,
        wsPath: String,
        wsUrl: String? = null,
    ): String {
        val query = "token=${URLEncoder.encode(token, Charsets.UTF_8.name())}"
        val path = when {
            wsPath.startsWith("/") -> wsPath
            wsPath.isEmpty() -> "/ws"
            else -> "/$wsPath"
        }

        if (!wsUrl.isNullOrEmpty() &&
            Regex("^(wss?|minibot-host)://", RegexOption.IGNORE_CASE).containsMatchIn(wsUrl)
        ) {
            val join = if (wsUrl.contains("?")) "&" else "?"
            return "$wsUrl$join$query"
        }

        val base = UrlHelpers.trimTrailingSlash(baseUrl)
        val lower = base.lowercase()
        return when {
            lower.startsWith("https://") -> "wss://${base.substring(8)}$path?$query"
            lower.startsWith("http://") -> "ws://${base.substring(7)}$path?$query"
            else -> "ws://127.0.0.1:8766$path?$query"
        }
    }

    fun health(
        baseUrl: String,
        client: OkHttpClient = Http.defaultClient(10_000),
    ): HealthResponse {
        val base = UrlHelpers.trimTrailingSlash(baseUrl)
        return Http.requestJson(client, "$base/health")
    }
}
