package me.liuyidi.minibot.client

import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BootstrapTests {
    @Test
    fun resolveWsUrlFromHttpBase() {
        val url = Bootstrap.resolveWsUrl(
            baseUrl = "http://127.0.0.1:8766/",
            token = "abc",
            wsPath = "/ws",
        )
        assertEquals("ws://127.0.0.1:8766/ws?token=abc", url)
    }

    @Test
    fun resolveWsUrlFromHttpsBase() {
        val url = Bootstrap.resolveWsUrl(
            baseUrl = "https://bot.liuyidi.me",
            token = "tok",
            wsPath = "ws",
        )
        assertEquals("wss://bot.liuyidi.me/ws?token=tok", url)
    }

    @Test
    fun resolveWsUrlPrefersServerWsUrl() {
        val url = Bootstrap.resolveWsUrl(
            baseUrl = "https://bot.liuyidi.me",
            token = "t",
            wsPath = "/ws",
            wsUrl = "wss://edge.example/ws",
        )
        assertEquals("wss://edge.example/ws?token=t", url)
    }

    @Test
    fun trimTrailingSlashPreservesScheme() {
        assertEquals("https://bot.liuyidi.me", UrlHelpers.trimTrailingSlash("https://bot.liuyidi.me/"))
    }

    @Test
    fun sessionKeyNormalize() {
        assertEquals("websocket:abc", SessionKey.normalize("abc"))
        assertEquals("websocket:abc", SessionKey.normalize("websocket:abc"))
        assertEquals("abc", SessionKey.bareId("websocket:abc"))
    }

    @Test
    fun inboundDeltaDecode() {
        val json = """{"event":"delta","chat_id":"c1","text":"hi","stream_id":"s1"}"""
        val ev = InboundDecoding.decode(json)
        assertTrue(ev is InboundEvent.Delta)
        val delta = ev as InboundEvent.Delta
        assertEquals("c1", delta.chatId)
        assertEquals("hi", delta.text)
        assertEquals("s1", delta.streamId)
    }

    @Test
    fun bootstrapResponseCodable() {
        val json = """
        {"token":"t1","ws_path":"/ws","expires_in":3600,"model_name":"demo","runtime_surface":"minibot"}
        """.trimIndent()
        val info = Json { ignoreUnknownKeys = true }.decodeFromString<BootstrapResponse>(json)
        assertEquals("t1", info.token)
        assertEquals("/ws", info.wsPath)
        assertEquals(3600, info.expiresIn)
        assertEquals("demo", info.modelName)
    }
}
