package me.liuyidi.minibot.client

import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonArray
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReference

class MinibotWsClient(
    url: String,
    private val reconnect: Boolean = true,
    private val maxBackoffMs: Int = 15_000,
    private val debug: Boolean = false,
    private var onReauth: (suspend () -> String?)? = null,
) {
    fun interface Unsubscribe {
        fun invoke()
    }

    data class OutboundMedia(val dataUrl: String, val name: String? = null)

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private val lock = Any()
    private val httpClient = OkHttpClient.Builder()
        .pingInterval(20, TimeUnit.SECONDS)
        .build()

    @Volatile private var currentUrl = url
    @Volatile private var socket: WebSocket? = null
    @Volatile private var statusValue = ConnectionStatus.IDLE
    @Volatile private var readyChatIdValue: String? = null
    private val intentionallyClosed = AtomicBoolean(false)
    private val reconnectAttempts = AtomicInteger(0)
    private var reconnectJob: Job? = null

    private val statusHandlers = ConcurrentHashMap<String, (ConnectionStatus) -> Unit>()
    private val errorHandlers = ConcurrentHashMap<String, (StreamError) -> Unit>()
    private val chatHandlers = ConcurrentHashMap<String, ConcurrentHashMap<String, (InboundEvent) -> Unit>>()
    private val pendingInboundByChat = ConcurrentHashMap<String, CopyOnWriteArrayList<InboundEvent>>()
    private val pendingInboundMax = 2000
    private val knownChats = ConcurrentHashMap.newKeySet<String>()
    private val sendQueue = CopyOnWriteArrayList<String>()
    private val pendingNewChat = AtomicReference<CompletableDeferred<String>?>(null)

    val status: ConnectionStatus get() = statusValue
    val defaultChatId: String? get() = readyChatIdValue

    fun updateUrl(url: String) {
        currentUrl = url
    }

    fun setOnReauth(fn: (suspend () -> String?)?) {
        onReauth = fn
    }

    fun onStatus(handler: (ConnectionStatus) -> Unit): Unsubscribe {
        val id = UUID.randomUUID().toString()
        statusHandlers[id] = handler
        handler(statusValue)
        return Unsubscribe { statusHandlers.remove(id) }
    }

    fun onError(handler: (StreamError) -> Unit): Unsubscribe {
        val id = UUID.randomUUID().toString()
        errorHandlers[id] = handler
        return Unsubscribe { errorHandlers.remove(id) }
    }

    fun onChat(chatId: String, handler: (InboundEvent) -> Unit): Unsubscribe {
        val id = UUID.randomUUID().toString()
        chatHandlers.getOrPut(chatId) { ConcurrentHashMap() }[id] = handler
        val pending = pendingInboundByChat.remove(chatId).orEmpty()
        pending.forEach(handler)
        attach(chatId)
        return Unsubscribe {
            chatHandlers[chatId]?.remove(id)
            if (chatHandlers[chatId].isNullOrEmpty()) chatHandlers.remove(chatId)
        }
    }

    fun connect() {
        synchronized(lock) {
            if (socket != null) return
            intentionallyClosed.set(false)
            setStatus(ConnectionStatus.CONNECTING)
            val request = Request.Builder().url(currentUrl).build()
            socket = httpClient.newWebSocket(request, listener)
        }
    }

    fun close() {
        intentionallyClosed.set(true)
        reconnectJob?.cancel()
        reconnectJob = null
        socket?.close(1001, null)
        socket = null
        setStatus(ConnectionStatus.CLOSED)
    }

    suspend fun newChat(timeoutMs: Long = 5_000, workspaceScope: WorkspaceScope? = null): String {
        val deferred = CompletableDeferred<String>()
        if (!pendingNewChat.compareAndSet(null, deferred)) {
            throw ApiError(0, "newChat already in flight")
        }
        val timeoutJob = scope.launch {
            delay(timeoutMs)
            if (pendingNewChat.compareAndSet(deferred, null)) {
                deferred.completeExceptionally(ApiError(0, "newChat timed out"))
            }
        }
        val frame = buildJsonObject {
            put("type", "new_chat")
            workspaceScope?.path?.let { path ->
                put("workspace_scope", buildJsonObject { put("path", path) })
            }
        }.toString()
        queueSend(frame)
        return try {
            deferred.await()
        } finally {
            timeoutJob.cancel()
            pendingNewChat.compareAndSet(deferred, null)
        }
    }

    fun attach(chatId: String) {
        knownChats.add(chatId)
        if (socket != null && statusValue == ConnectionStatus.OPEN) {
            queueSend(buildJsonObject {
                put("type", "attach")
                put("chat_id", chatId)
            }.toString())
        }
    }

    fun sendMessage(
        chatId: String,
        content: String,
        media: List<OutboundMedia>? = null,
        turnId: String? = null,
    ) {
        knownChats.add(chatId)
        val frame = buildJsonObject {
            put("type", "message")
            put("chat_id", chatId)
            put("content", content)
            put("webui", true)
            turnId?.let { put("turn_id", it) }
            if (!media.isNullOrEmpty()) {
                put(
                    "media",
                    buildJsonArray {
                        media.forEach { item ->
                            add(
                                buildJsonObject {
                                    put("data_url", item.dataUrl)
                                    item.name?.let { put("name", it) }
                                },
                            )
                        }
                    },
                )
            }
        }.toString()
        queueSend(frame)
    }

    fun abort(chatId: String) {
        queueSend(buildJsonObject {
            put("type", "abort")
            put("chat_id", chatId)
        }.toString())
    }

    fun send(frame: JsonObject) {
        queueSend(frame.toString())
    }

    private val listener = object : WebSocketListener() {
        override fun onOpen(webSocket: WebSocket, response: Response) {
            handleOpen()
        }

        override fun onMessage(webSocket: WebSocket, text: String) {
            handleMessage(text)
        }

        override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
            webSocket.close(code, reason)
        }

        override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
            handleClose()
        }

        override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
            if (debug) println("[minibot ws] failure: ${t.message}")
            handleClose()
        }
    }

    private fun setStatus(status: ConnectionStatus) {
        if (statusValue == status) return
        statusValue = status
        statusHandlers.values.forEach { it(status) }
    }

    private fun handleOpen() {
        setStatus(ConnectionStatus.OPEN)
        reconnectAttempts.set(0)
        knownChats.forEach { chatId ->
            rawSend(buildJsonObject {
                put("type", "attach")
                put("chat_id", chatId)
            }.toString())
        }
        val queued = sendQueue.toList()
        sendQueue.clear()
        queued.forEach(::rawSend)
    }

    private fun handleMessage(text: String) {
        val parsed = InboundDecoding.decode(text) ?: run {
            if (debug) println("[minibot ws] invalid JSON")
            return
        }
        if (debug) println("[minibot ws] $parsed")

        when (parsed) {
            is InboundEvent.Ready -> {
                readyChatIdValue = parsed.chatId
                knownChats.add(parsed.chatId)
                return
            }
            is InboundEvent.Attached -> {
                knownChats.add(parsed.chatId)
                pendingNewChat.getAndSet(null)?.complete(parsed.chatId)
                dispatch(parsed.chatId, parsed)
                return
            }
            is InboundEvent.Error -> {
                if (parsed.detail == "workspace_scope_rejected") {
                    emitError(StreamError.WorkspaceScopeRejected(parsed.reason, parsed.chatId))
                }
                pendingNewChat.getAndSet(null)
                    ?.completeExceptionally(ApiError(0, parsed.detail ?: "server error"))
            }
            else -> Unit
        }

        parsed.chatId?.let { dispatch(it, parsed) }
    }

    private fun dispatch(chatId: String, ev: InboundEvent) {
        val handlers = chatHandlers[chatId]?.values?.toList().orEmpty()
        if (handlers.isEmpty()) {
            val q = pendingInboundByChat.getOrPut(chatId) { CopyOnWriteArrayList() }
            q.add(ev)
            while (q.size > pendingInboundMax) q.removeAt(0)
            return
        }
        handlers.forEach { it(ev) }
    }

    private fun handleClose() {
        socket = null
        pendingNewChat.getAndSet(null)?.completeExceptionally(ApiError(0, "socket closed"))
        if (intentionallyClosed.get() || !reconnect) {
            setStatus(ConnectionStatus.CLOSED)
            return
        }
        scheduleReconnect()
    }

    private fun emitError(error: StreamError) {
        errorHandlers.values.forEach { it(error) }
    }

    private fun scheduleReconnect() {
        setStatus(ConnectionStatus.RECONNECTING)
        val attempt = reconnectAttempts.getAndIncrement()
        val delayMs = minOf(500L * (1 shl minOf(attempt, 5)), maxBackoffMs.toLong())
        reconnectJob?.cancel()
        reconnectJob = scope.launch {
            delay(delayMs)
            onReauth?.invoke()?.let { updateUrl(it) }
            connect()
        }
    }

    private fun queueSend(frame: String) {
        val open = socket != null && statusValue == ConnectionStatus.OPEN
        if (open) {
            rawSend(frame)
            return
        }
        sendQueue.add(frame)
        if (socket == null) connect()
    }

    private fun rawSend(frame: String) {
        val ws = socket
        if (ws == null || !ws.send(frame)) {
            sendQueue.add(frame)
            if (debug) println("[minibot ws] send failed / queued")
        }
    }
}
