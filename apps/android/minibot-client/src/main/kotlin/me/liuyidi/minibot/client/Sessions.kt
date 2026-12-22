package me.liuyidi.minibot.client

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import okhttp3.OkHttpClient
import java.net.URLEncoder

class SessionsApi(
    private val getBaseUrl: () -> String,
    private val getToken: () -> String,
    private val client: OkHttpClient = Http.defaultClient(),
) {
    private fun base(): String = UrlHelpers.trimTrailingSlash(getBaseUrl())

    private fun token(): String {
        val t = getToken()
        if (t.isEmpty()) {
            throw ApiError(401, "Not bootstrapped: call client.bootstrap() first")
        }
        return t
    }

    private fun authHeaders(): Map<String, String> =
        mapOf("Authorization" to "Bearer ${token()}")

    fun list(): List<SessionSummary> {
        val body = Http.requestJson<SessionsListResponse>(
            client,
            "${base()}/api/sessions",
            headers = authHeaders(),
        )
        return body.sessions.map { row ->
            val id = row.id ?: row.key?.let(SessionKey::bareId).orEmpty()
            val key = SessionKey.normalize(row.key ?: id)
            SessionSummary(
                id = id,
                key = key,
                title = row.title.orEmpty(),
                preview = row.preview.orEmpty(),
                workspacePath = row.workspacePath,
                createdAt = row.createdAt,
                updatedAt = row.updatedAt,
            )
        }
    }

    fun create(title: String = "", workspacePath: String? = null): SessionSummary {
        val payload = Http.json.encodeToString(
            CreateSessionBody(title = title, workspacePath = workspacePath),
        )
        val row = Http.requestJson<SessionRow>(
            client,
            "${base()}/api/sessions",
            method = "POST",
            headers = authHeaders() + ("Content-Type" to "application/json"),
            body = payload,
        )
        val id = row.id.orEmpty()
        return SessionSummary(
            id = id,
            key = SessionKey.normalize(row.key ?: id),
            title = row.title.orEmpty(),
            preview = row.preview.orEmpty(),
            workspacePath = row.workspacePath,
            createdAt = row.createdAt,
            updatedAt = row.updatedAt,
        )
    }

    fun getThread(idOrKey: String): WebuiThreadPayload? {
        val key = SessionKey.normalize(idOrKey)
        val encoded = URLEncoder.encode(key, Charsets.UTF_8.name()).replace("+", "%20")
        val (code, text) = Http.fetch(
            client,
            "${base()}/api/sessions/$encoded/webui-thread",
            headers = authHeaders(),
        )
        if (code == 404) return null
        if (code !in 200..299) {
            throw ApiError(code, text.ifBlank { "HTTP $code" })
        }
        return Http.json.decodeFromString(text)
    }

    fun delete(idOrKey: String) {
        val key = SessionKey.normalize(idOrKey)
        val encoded = URLEncoder.encode(key, Charsets.UTF_8.name()).replace("+", "%20")
        val (code, text) = Http.fetch(
            client,
            "${base()}/api/sessions/$encoded/delete",
            headers = authHeaders(),
        )
        if (code !in 200..299) {
            throw ApiError(code, text.ifBlank { "HTTP $code" })
        }
    }
}

@Serializable
private data class SessionsListResponse(val sessions: List<SessionRow>)

@Serializable
private data class SessionRow(
    val id: String? = null,
    val key: String? = null,
    val title: String? = null,
    val preview: String? = null,
    @SerialName("workspace_path") val workspacePath: String? = null,
    @SerialName("created_at") val createdAt: String? = null,
    @SerialName("updated_at") val updatedAt: String? = null,
)

@Serializable
private data class CreateSessionBody(
    val title: String,
    @SerialName("workspace_path") val workspacePath: String? = null,
)
