package me.liuyidi.minibot.client

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import okhttp3.Response
import java.util.concurrent.TimeUnit

data class ApiError(
    val status: Int,
    override val message: String,
    val code: String? = null,
) : Exception(message) {
    companion object {
        fun parseDetail(raw: String): String? {
            val trimmed = raw.trim()
            if (!trimmed.startsWith("{")) return null
            return runCatching {
                val obj = Json.parseToJsonElement(trimmed) as? JsonObject ?: return null
                obj["detail"]?.jsonPrimitive?.content
            }.getOrNull()
        }

        fun fromHttp(status: Int, body: String): ApiError {
            val text = body.trim()
            val detail = parseDetail(text)
            return ApiError(
                status = status,
                message = detail ?: text.ifEmpty { "HTTP $status" },
            )
        }
    }
}

object SessionKey {
    fun normalize(idOrKey: String): String {
        val raw = idOrKey.trim()
        if (raw.isEmpty()) return raw
        return if (raw.contains(":")) raw else "websocket:$raw"
    }

    fun bareId(idOrKey: String): String {
        val key = normalize(idOrKey)
        val idx = key.indexOf(':')
        return if (idx >= 0) key.substring(idx + 1) else key
    }
}

object UrlHelpers {
    fun trimTrailingSlash(url: String): String {
        var s = url.trim()
        while (s.endsWith("/")) s = s.dropLast(1)
        return s
    }

    /** Resolve a thread media URL that may be absolute, `data:`, or `/api/media/...`. */
    fun resolveMediaUrl(raw: String?, baseUrl: String): String? {
        val value = raw?.trim().orEmpty()
        if (value.isEmpty()) return null
        if (value.startsWith("data:") || value.startsWith("http://") || value.startsWith("https://")) {
            return value
        }
        val base = trimTrailingSlash(baseUrl)
        return if (value.startsWith("/")) base + value else "$base/$value"
    }
}

internal object Http {
    const val DEFAULT_TIMEOUT_MS = 20_000L

    val json = Json {
        ignoreUnknownKeys = true
        isLenient = true
        encodeDefaults = true
    }

    val JSON_MEDIA = "application/json; charset=utf-8".toMediaType()

    fun defaultClient(timeoutMs: Long = DEFAULT_TIMEOUT_MS): OkHttpClient =
        OkHttpClient.Builder()
            .connectTimeout(timeoutMs, TimeUnit.MILLISECONDS)
            .readTimeout(timeoutMs, TimeUnit.MILLISECONDS)
            .writeTimeout(timeoutMs, TimeUnit.MILLISECONDS)
            .build()

    inline fun <reified T> requestJson(
        client: OkHttpClient,
        url: String,
        method: String = "GET",
        headers: Map<String, String> = emptyMap(),
        body: String? = null,
    ): T {
        val builder = Request.Builder().url(url)
        headers.forEach { (k, v) -> builder.header(k, v) }
        val requestBody = body?.toRequestBody(JSON_MEDIA)
        builder.method(method, if (method == "GET" || method == "HEAD") null else requestBody ?: "".toRequestBody())
        client.newCall(builder.build()).execute().use { response ->
            val text = response.body?.string().orEmpty()
            if (!response.isSuccessful) {
                throw ApiError.fromHttp(response.code, text)
            }
            ensureJson(response, text)
            return runCatching { json.decodeFromString<T>(text) }
                .getOrElse { throw ApiError(response.code, "JSON decode failed: ${it.message}") }
        }
    }

    fun fetch(
        client: OkHttpClient,
        url: String,
        method: String = "GET",
        headers: Map<String, String> = emptyMap(),
        body: String? = null,
    ): Pair<Int, String> {
        val builder = Request.Builder().url(url)
        headers.forEach { (k, v) -> builder.header(k, v) }
        val requestBody = body?.toRequestBody(JSON_MEDIA)
        builder.method(method, if (method == "GET" || method == "HEAD") null else requestBody ?: "".toRequestBody())
        client.newCall(builder.build()).execute().use { response ->
            return response.code to response.body?.string().orEmpty()
        }
    }

    private fun ensureJson(response: Response, text: String) {
        val contentType = response.header("Content-Type")?.lowercase().orEmpty()
        if (contentType.contains("application/json") || text.isEmpty()) return
        if (text.trim().lowercase().startsWith("<!doctype")) {
            throw ApiError(
                response.code,
                "Gateway returned HTML instead of JSON. Is baseUrl pointing at minibot?",
            )
        }
        throw ApiError(response.code, "Gateway returned a non-JSON response.")
    }
}
