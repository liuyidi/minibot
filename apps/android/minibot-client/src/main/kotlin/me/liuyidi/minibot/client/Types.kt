package me.liuyidi.minibot.client

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement

/** Shared protocol types aligned with `packages/minibot-client` / `docs/client-api.md`. */

@Serializable
data class BootstrapResponse(
    val token: String,
    @SerialName("ws_path") val wsPath: String,
    @SerialName("expires_in") val expiresIn: Int,
    @SerialName("model_name") val modelName: String? = null,
    @SerialName("runtime_surface") val runtimeSurface: String? = null,
    @SerialName("ws_url") val wsUrl: String? = null,
)

@Serializable
data class HealthResponse(
    val status: String,
    val runtime: String? = null,
)

@Serializable
data class SessionSummary(
    val id: String,
    val key: String,
    val title: String = "",
    val preview: String = "",
    @SerialName("workspace_path") val workspacePath: String? = null,
    @SerialName("created_at") val createdAt: String? = null,
    @SerialName("updated_at") val updatedAt: String? = null,
)

/** Historical attachment from `/api/sessions/.../webui-thread` (`media[]`). */
@Serializable
data class ThreadMediaAttachment(
    val kind: String? = null,
    val url: String? = null,
    val name: String? = null,
)

@Serializable
data class ThreadMessage(
    val id: String,
    val role: String,
    val content: String,
    val kind: String? = null,
    val reasoning: String? = null,
    val createdAt: Double? = null,
    val media: List<ThreadMediaAttachment>? = null,
)

@Serializable
data class WebuiThreadPayload(
    val schemaVersion: Int? = null,
    val sessionKey: String? = null,
    val messages: List<ThreadMessage> = emptyList(),
)

enum class ConnectionStatus {
    IDLE,
    CONNECTING,
    OPEN,
    RECONNECTING,
    CLOSED,
    ERROR,
}

@Serializable
data class WorkspaceScope(
    val path: String? = null,
)

sealed class StreamError : Exception() {
    data object MessageTooBig : StreamError()
    data class WorkspaceScopeRejected(
        val reason: String?,
        val chatId: String?,
    ) : StreamError()
}

/** Inbound multiplex frames. Unknown events decode as [InboundEvent.Unknown]. */
sealed class InboundEvent {
    abstract val chatId: String?

    data class Ready(override val chatId: String, val clientId: String?) : InboundEvent()
    data class Attached(override val chatId: String) : InboundEvent()
    data class Message(override val chatId: String, val text: String, val kind: String?) : InboundEvent()
    data class Delta(override val chatId: String, val text: String, val streamId: String?) : InboundEvent()
    data class StreamEnd(override val chatId: String, val streamId: String?, val text: String?) : InboundEvent()
    data class ReasoningDelta(override val chatId: String, val text: String, val streamId: String?) : InboundEvent()
    data class ReasoningEnd(override val chatId: String, val streamId: String?) : InboundEvent()
    data class TurnEnd(override val chatId: String, val latencyMs: Double?) : InboundEvent()
    data class Error(override val chatId: String?, val detail: String?, val reason: String?) : InboundEvent()
    data class Unknown(
        val event: String,
        override val chatId: String?,
        val raw: Map<String, JsonElement>,
    ) : InboundEvent()
}
