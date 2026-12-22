package me.liuyidi.minibot.client

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.jsonPrimitive

internal object InboundDecoding {
    private val json = Json { ignoreUnknownKeys = true }

    fun decode(text: String): InboundEvent? {
        val element = runCatching { json.parseToJsonElement(text) }.getOrNull() ?: return null
        val obj = element as? JsonObject ?: return null
        val event = obj["event"]?.jsonPrimitive?.contentOrNull ?: return null
        val chatId = obj["chat_id"]?.jsonPrimitive?.contentOrNull

        return when (event) {
            "ready" -> {
                chatId ?: return null
                InboundEvent.Ready(chatId, obj["client_id"]?.jsonPrimitive?.contentOrNull)
            }
            "attached" -> {
                chatId ?: return null
                InboundEvent.Attached(chatId)
            }
            "message" -> {
                chatId ?: return null
                InboundEvent.Message(
                    chatId,
                    obj["text"]?.jsonPrimitive?.contentOrNull.orEmpty(),
                    obj["kind"]?.jsonPrimitive?.contentOrNull,
                )
            }
            "delta" -> {
                chatId ?: return null
                InboundEvent.Delta(
                    chatId,
                    obj["text"]?.jsonPrimitive?.contentOrNull.orEmpty(),
                    obj["stream_id"]?.jsonPrimitive?.contentOrNull,
                )
            }
            "stream_end" -> {
                chatId ?: return null
                InboundEvent.StreamEnd(
                    chatId,
                    obj["stream_id"]?.jsonPrimitive?.contentOrNull,
                    obj["text"]?.jsonPrimitive?.contentOrNull,
                )
            }
            "reasoning_delta" -> {
                chatId ?: return null
                InboundEvent.ReasoningDelta(
                    chatId,
                    obj["text"]?.jsonPrimitive?.contentOrNull.orEmpty(),
                    obj["stream_id"]?.jsonPrimitive?.contentOrNull,
                )
            }
            "reasoning_end" -> {
                chatId ?: return null
                InboundEvent.ReasoningEnd(chatId, obj["stream_id"]?.jsonPrimitive?.contentOrNull)
            }
            "turn_end" -> {
                chatId ?: return null
                val latency = obj["latency_ms"]?.jsonPrimitive?.doubleOrNull
                InboundEvent.TurnEnd(chatId, latency)
            }
            "error" -> InboundEvent.Error(
                chatId,
                obj["detail"]?.jsonPrimitive?.contentOrNull,
                obj["reason"]?.jsonPrimitive?.contentOrNull,
            )
            else -> InboundEvent.Unknown(event, chatId, obj.mapValues { it.value })
        }
    }
}
