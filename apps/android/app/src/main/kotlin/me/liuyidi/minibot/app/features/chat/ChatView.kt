package me.liuyidi.minibot.app.features.chat

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.Send
import androidx.compose.material.icons.outlined.AttachFile
import androidx.compose.material.icons.outlined.ContentCopy
import androidx.compose.material.icons.outlined.Image
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import me.liuyidi.minibot.app.features.chat.aielements.ChatAttachment
import me.liuyidi.minibot.app.features.chat.aielements.ChatAttachmentLimits
import me.liuyidi.minibot.app.features.chat.aielements.getAttachmentLabel
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold
import me.liuyidi.minibot.client.ConnectionStatus
import me.liuyidi.minibot.client.InboundEvent
import me.liuyidi.minibot.client.MinibotWsClient
import me.liuyidi.minibot.client.SessionKey
import me.liuyidi.minibot.client.SessionSummary
import me.liuyidi.minibot.client.UrlHelpers
import java.io.ByteArrayOutputStream
import java.util.UUID

data class ChatMessage(
    val id: String,
    val role: String,
    val content: String,
    val reasoning: String = "",
    val attachments: List<ChatAttachment> = emptyList(),
    val isStreaming: Boolean = false,
)

@Composable
fun ChatView(
    appModel: AppModel,
    session: SessionSummary,
    onBack: () -> Unit,
) {
    val brand = LocalBrand.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"

    val messages = remember { mutableStateListOf<ChatMessage>() }
    var draft by remember { mutableStateOf("") }
    val pending = remember { mutableStateListOf<ChatAttachment>() }
    var isStreaming by remember { mutableStateOf(false) }
    var errorText by remember { mutableStateOf<String?>(null) }
    var streamingAssistantId by remember { mutableStateOf<String?>(null) }
    var isImporting by remember { mutableStateOf(false) }
    val chatId = remember(session.key) { SessionKey.bareId(session.key) }
    var unsub by remember { mutableStateOf<MinibotWsClient.Unsubscribe?>(null) }
    val listState = rememberLazyListState()

    val canSend = (draft.trim().isNotEmpty() || pending.isNotEmpty()) && !isStreaming && !isImporting

    fun finishStream() {
        isStreaming = false
        streamingAssistantId?.let { id ->
            val idx = messages.indexOfFirst { it.id == id }
            if (idx >= 0) messages[idx] = messages[idx].copy(isStreaming = false)
        }
        streamingAssistantId = null
    }

    fun handle(event: InboundEvent) {
        when (event) {
            is InboundEvent.Delta -> {
                val id = streamingAssistantId ?: return
                val idx = messages.indexOfFirst { it.id == id }
                if (idx >= 0) messages[idx] = messages[idx].copy(content = messages[idx].content + event.text)
            }
            is InboundEvent.Message -> {
                if (event.kind == "reasoning") return
                if (event.text.isEmpty()) return
                val id = streamingAssistantId ?: return
                val idx = messages.indexOfFirst { it.id == id }
                if (idx >= 0 && messages[idx].content.isEmpty()) {
                    messages[idx] = messages[idx].copy(content = event.text)
                }
            }
            is InboundEvent.ReasoningDelta -> {
                val id = streamingAssistantId ?: return
                val idx = messages.indexOfFirst { it.id == id }
                if (idx >= 0) messages[idx] = messages[idx].copy(reasoning = messages[idx].reasoning + event.text)
            }
            is InboundEvent.ReasoningEnd, is InboundEvent.StreamEnd, is InboundEvent.TurnEnd -> finishStream()
            is InboundEvent.Error -> {
                errorText = event.detail ?: event.reason ?: "stream error"
                finishStream()
            }
            else -> Unit
        }
    }

    LaunchedEffect(session.key) {
        val client = appModel.client.value
        if (client == null) {
            errorText = "Client not ready — check Settings / pull to refresh Sessions"
            return@LaunchedEffect
        }
        if (!appModel.bootstrapped.value) appModel.ensureReady()
        try {
            val thread = withContext(Dispatchers.IO) { client.sessions.getThread(session.key) }
            if (thread != null) {
                val base = client.baseUrl
                messages.clear()
                messages.addAll(
                    thread.messages
                        .filter { it.role == "user" || it.role == "assistant" }
                        .map { row ->
                            ChatMessage(
                                id = row.id,
                                role = row.role,
                                content = row.content,
                                reasoning = row.reasoning.orEmpty(),
                                attachments = row.media.orEmpty().map { media ->
                                    val kind = media.kind.orEmpty().lowercase()
                                    val mediaType = when {
                                        kind == "image" || kind.startsWith("image") -> "image/jpeg"
                                        kind == "video" -> "video/mp4"
                                        else -> "application/octet-stream"
                                    }
                                    ChatAttachment.file(
                                        url = UrlHelpers.resolveMediaUrl(media.url, base),
                                        filename = media.name,
                                        mediaType = mediaType,
                                    )
                                },
                            )
                        },
                )
            }
        } catch (e: Exception) {
            errorText = e.message
        }
        val ws = client.ensureWs()
        if (ws.status != ConnectionStatus.OPEN) ws.connect()
        unsub?.invoke()
        unsub = ws.onChat(chatId) { event ->
            scope.launch { handle(event) }
        }
    }

    DisposableEffect(Unit) {
        onDispose {
            unsub?.invoke()
            unsub = null
        }
    }

    LaunchedEffect(messages.size, messages.lastOrNull()?.content) {
        if (messages.isNotEmpty()) listState.animateScrollToItem(messages.lastIndex)
    }

    val imagePicker = rememberLauncherForActivityResult(ActivityResultContracts.GetMultipleContents()) { uris ->
        scope.launch {
            isImporting = true
            try {
                for (uri in uris) {
                    if (pending.size >= ChatAttachmentLimits.MaxCount) {
                        errorText = "最多添加 ${ChatAttachmentLimits.MaxCount} 个附件"
                        break
                    }
                    val bytes = withContext(Dispatchers.IO) { readBytes(context, uri) } ?: continue
                    val encoded = encodeImage(bytes, "photo.jpg")
                    if (encoded == null) {
                        errorText = "图片过大或无法编码（单文件 ≤ 6MB）"
                        continue
                    }
                    pending.add(encoded)
                }
            } finally {
                isImporting = false
            }
        }
    }

    val filePicker = rememberLauncherForActivityResult(ActivityResultContracts.OpenMultipleDocuments()) { uris ->
        scope.launch {
            for (uri in uris) {
                if (pending.size >= ChatAttachmentLimits.MaxCount) {
                    errorText = "最多添加 ${ChatAttachmentLimits.MaxCount} 个附件"
                    break
                }
                val bytes = withContext(Dispatchers.IO) { readBytes(context, uri) } ?: continue
                if (bytes.size > ChatAttachmentLimits.MaxFileBytes) {
                    errorText = "文件过大（单文件 ≤ 6MB）"
                    continue
                }
                val name = uri.lastPathSegment?.substringAfterLast('/') ?: "file"
                val mime = context.contentResolver.getType(uri) ?: "application/octet-stream"
                if (!isAllowedUploadMime(mime)) {
                    errorText = "不支持的文件类型：$mime"
                    continue
                }
                if (mime.startsWith("image/")) {
                    encodeImage(bytes, name)?.let { pending.add(it) }
                        ?: run { errorText = "图片过大或无法编码（单文件 ≤ 6MB）" }
                } else {
                    pending.add(ChatAttachment.file(filename = name, mediaType = mime, localData = bytes))
                }
            }
        }
    }

    fun send() {
        val text = draft.trim()
        val attachments = pending.toList()
        val client = appModel.client.value ?: return
        if (!canSend) return
        draft = ""
        pending.clear()
        messages.add(ChatMessage(UUID.randomUUID().toString(), "user", text, attachments = attachments))
        val assistantId = UUID.randomUUID().toString()
        streamingAssistantId = assistantId
        messages.add(ChatMessage(assistantId, "assistant", "", isStreaming = true))
        isStreaming = true
        errorText = null
        val media = attachments.mapNotNull { item ->
            item.dataUrl?.let { MinibotWsClient.OutboundMedia(it, item.filename) }
        }
        client.ws.sendMessage(chatId, text, media.takeIf { it.isNotEmpty() })
    }

    fun abort() {
        appModel.client.value?.ws?.abort(chatId)
        finishStream()
    }

    NestedScaffold(
        title = session.title.ifEmpty { if (zh) "对话" else "Chat" },
        onBack = onBack,
    ) { padding ->
        Column(Modifier.fillMaxSize().padding(padding)) {
            LazyColumn(
                state = listState,
                modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                if (messages.isEmpty()) {
                    item {
                        Column(Modifier.padding(vertical = 48.dp)) {
                            Text(if (zh) "开始对话" else "Start chatting", color = brand.heading, fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                            Text(
                                if (zh) "输入消息，或点下方建议快速开始。" else "Type a message or tap a suggestion.",
                                color = brand.textSecondary,
                                fontSize = 14.sp,
                            )
                        }
                    }
                }
                items(messages, key = { it.id }) { msg ->
                    ChatMessageRow(msg)
                }
            }

            errorText?.let {
                Text(it, color = brand.red, fontSize = 13.sp, modifier = Modifier.padding(horizontal = 16.dp, vertical = 6.dp))
            }

            if (messages.isEmpty()) {
                Row(
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 4.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    listOf(
                        if (zh) "总结一下当前会话" else "Summarize this chat",
                        if (zh) "帮我写一段回复" else "Draft a reply",
                        if (zh) "列出可执行的下一步" else "List next steps",
                    ).forEach { tip ->
                        Text(
                            tip,
                            color = brand.text,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Medium,
                            modifier = Modifier
                                .clip(RoundedCornerShape(50))
                                .background(brand.card)
                                .border(0.5.dp, brand.border, RoundedCornerShape(50))
                                .clickable { draft = tip }
                                .padding(horizontal = 12.dp, vertical = 8.dp),
                        )
                    }
                }
            }

            Column(
                Modifier
                    .fillMaxWidth()
                    .background(brand.card),
            ) {
                Box(Modifier.fillMaxWidth().height(0.5.dp).background(brand.composerBorder))
                Column(Modifier.padding(horizontal = 12.dp, vertical = 10.dp)) {
                    if (pending.isNotEmpty()) {
                        Row(
                            Modifier.padding(bottom = 8.dp),
                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                        ) {
                            pending.forEach { item ->
                                Text(
                                    getAttachmentLabel(item),
                                    color = brand.text,
                                    fontSize = 12.sp,
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(brand.lightGray)
                                        .clickable { pending.removeAll { it.id == item.id } }
                                        .padding(horizontal = 10.dp, vertical = 6.dp),
                                )
                            }
                        }
                    }

                    BasicTextField(
                        value = draft,
                        onValueChange = { draft = it },
                        textStyle = TextStyle(color = brand.text, fontSize = 16.sp),
                        cursorBrush = SolidColor(brand.primary),
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(16.dp))
                            .background(brand.background)
                            .border(0.5.dp, brand.composerBorder, RoundedCornerShape(16.dp))
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        decorationBox = { inner ->
                            Box {
                                if (draft.isEmpty()) {
                                    Text(if (zh) "输入消息" else "Message…", color = brand.textSecondary, fontSize = 16.sp)
                                }
                                inner()
                            }
                        },
                    )

                    Spacer(Modifier.height(8.dp))
                    Row(
                        Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        ComposerIconButton(
                            icon = Icons.Outlined.Image,
                            label = if (zh) "图片" else "Photo",
                            enabled = !isStreaming && !isImporting && pending.size < ChatAttachmentLimits.MaxCount,
                            onClick = { imagePicker.launch("image/*") },
                        )
                        Spacer(Modifier.width(6.dp))
                        ComposerIconButton(
                            icon = Icons.Outlined.AttachFile,
                            label = if (zh) "文件" else "File",
                            enabled = !isStreaming && !isImporting && pending.size < ChatAttachmentLimits.MaxCount,
                            onClick = { filePicker.launch(arrayOf("*/*")) },
                        )
                        Spacer(Modifier.weight(1f))
                        if (isStreaming) {
                            Text(
                                if (zh) "停止" else "Stop",
                                color = brand.red,
                                fontSize = 15.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier
                                    .clickable { abort() }
                                    .padding(horizontal = 8.dp, vertical = 8.dp),
                            )
                        } else {
                            Box(
                                Modifier
                                    .size(36.dp)
                                    .clip(CircleShape)
                                    .background(brand.primary)
                                    .alpha(if (canSend) 1f else 0.35f)
                                    .clickable(enabled = canSend) { send() },
                                contentAlignment = Alignment.Center,
                            ) {
                                Icon(
                                    Icons.AutoMirrored.Outlined.Send,
                                    contentDescription = if (zh) "发送" else "Send",
                                    tint = brand.onPrimary,
                                    modifier = Modifier.size(18.dp),
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ComposerIconButton(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    label: String,
    enabled: Boolean,
    onClick: () -> Unit,
) {
    val brand = LocalBrand.current
    Box(
        Modifier
            .size(34.dp)
            .clip(CircleShape)
            .background(brand.lightGray)
            .clickable(enabled = enabled, onClick = onClick),
        contentAlignment = Alignment.Center,
    ) {
        Icon(icon, contentDescription = label, tint = brand.textSecondary, modifier = Modifier.size(18.dp))
    }
}

@Composable
private fun ChatMessageRow(message: ChatMessage) {
    val brand = LocalBrand.current
    val context = LocalContext.current
    val isUser = message.role == "user"
    Row(
        Modifier.fillMaxWidth(),
        horizontalArrangement = if (isUser) Arrangement.End else Arrangement.Start,
    ) {
        if (isUser) Spacer(Modifier.width(48.dp))
        Column(
            modifier = if (isUser) {
                Modifier.widthIn(max = 320.dp)
            } else {
                Modifier.weight(1f)
            },
            horizontalAlignment = if (isUser) Alignment.End else Alignment.Start,
        ) {
            if (message.reasoning.isNotEmpty()) {
                Text(
                    message.reasoning,
                    color = brand.textSecondary,
                    fontSize = 12.sp,
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(brand.lightGray)
                        .padding(10.dp),
                )
                Spacer(Modifier.height(8.dp))
            }
            if (message.attachments.isNotEmpty()) {
                message.attachments.forEach {
                    Text(getAttachmentLabel(it), color = brand.muted, fontSize = 12.sp)
                }
                Spacer(Modifier.height(4.dp))
            }
            if (message.content.isNotEmpty() || message.isStreaming) {
                Text(
                    text = message.content.ifEmpty { if (message.isStreaming) "回复中…" else "" },
                    color = if (isUser) brand.userBubbleText else brand.text,
                    fontSize = 16.sp,
                    modifier = if (isUser) {
                        Modifier
                            .clip(RoundedCornerShape(18.dp))
                            .background(brand.userBubble)
                            .padding(horizontal = 14.dp, vertical = 10.dp)
                    } else {
                        Modifier
                    },
                )
            }
            if (!isUser && message.content.isNotEmpty() && !message.isStreaming) {
                Spacer(Modifier.height(2.dp))
                Box(
                    Modifier
                        .size(28.dp)
                        .clip(RoundedCornerShape(6.dp))
                        .background(brand.lightGray)
                        .clickable {
                            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                            cm.setPrimaryClip(ClipData.newPlainText("minibot", message.content))
                        },
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        Icons.Outlined.ContentCopy,
                        contentDescription = null,
                        tint = brand.textSecondary,
                        modifier = Modifier.size(13.dp),
                    )
                }
            }
        }
        if (!isUser) Spacer(Modifier.width(8.dp))
    }
}

private fun readBytes(context: Context, uri: Uri): ByteArray? =
    runCatching { context.contentResolver.openInputStream(uri)?.use { it.readBytes() } }.getOrNull()

private fun encodeImage(bytes: ByteArray, preferredName: String): ChatAttachment? {
    val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
    var quality = 85
    var jpeg: ByteArray? = null
    while (quality >= 45) {
        val out = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)
        jpeg = out.toByteArray()
        if ((jpeg?.size ?: Int.MAX_VALUE) <= ChatAttachmentLimits.MaxFileBytes) break
        quality -= 10
    }
    val data = jpeg ?: return null
    if (data.size > ChatAttachmentLimits.MaxFileBytes) return null
    val name = if (preferredName.lowercase().endsWith(".jpg") || preferredName.lowercase().endsWith(".jpeg")) {
        preferredName
    } else {
        preferredName.substringBeforeLast('.', preferredName) + ".jpg"
    }
    return ChatAttachment.file(filename = name, mediaType = "image/jpeg", localData = data)
}

private fun isAllowedUploadMime(mime: String): Boolean {
    val allowed = setOf(
        "image/png", "image/jpeg", "image/webp", "image/gif",
        "video/mp4", "video/webm", "video/quicktime",
        "application/json", "application/pdf", "application/toml",
        "application/vnd.openxmlformats-officedocument.presentationml.presentation",
        "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "application/x-yaml", "application/xhtml+xml", "application/xml", "application/yaml",
        "text/csv", "text/html", "text/markdown", "text/plain", "text/xml", "text/yaml",
    )
    return mime in allowed
}
