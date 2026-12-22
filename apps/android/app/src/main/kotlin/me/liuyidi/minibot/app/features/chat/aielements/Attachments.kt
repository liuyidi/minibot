package me.liuyidi.minibot.app.features.chat.aielements

import android.util.Base64
import java.util.UUID

enum class AttachmentMediaCategory { Image, Video, Audio, Document, Source, Unknown }
enum class AttachmentVariant { Grid, Inline, List }
enum class ChatAttachmentKind { File, SourceDocument }

data class ChatAttachment(
    val id: String = UUID.randomUUID().toString(),
    val kind: ChatAttachmentKind = ChatAttachmentKind.File,
    val url: String? = null,
    val filename: String? = null,
    val title: String? = null,
    val mediaType: String? = null,
    val localData: ByteArray? = null,
) {
    val dataUrl: String?
        get() {
            val data = localData ?: return null
            val type = mediaType?.takeIf { it.isNotEmpty() } ?: return null
            val b64 = Base64.encodeToString(data, Base64.NO_WRAP)
            return "data:$type;base64,$b64"
        }

    override fun equals(other: Any?): Boolean {
        if (this === other) return true
        if (other !is ChatAttachment) return false
        return id == other.id && kind == other.kind && url == other.url &&
            filename == other.filename && title == other.title && mediaType == other.mediaType &&
            localData.contentEquals(other.localData)
    }

    override fun hashCode(): Int = id.hashCode()

    companion object {
        fun file(
            id: String = UUID.randomUUID().toString(),
            url: String? = null,
            filename: String? = null,
            mediaType: String? = null,
            localData: ByteArray? = null,
        ) = ChatAttachment(id, ChatAttachmentKind.File, url, filename, null, mediaType, localData)
    }
}

object ChatAttachmentLimits {
    const val MaxCount = 4
    const val MaxFileBytes = 6 * 1024 * 1024
}

fun getMediaCategory(data: ChatAttachment): AttachmentMediaCategory {
    if (data.kind == ChatAttachmentKind.SourceDocument) return AttachmentMediaCategory.Source
    val mediaType = data.mediaType.orEmpty()
    return when {
        mediaType.startsWith("image/") -> AttachmentMediaCategory.Image
        mediaType.startsWith("video/") -> AttachmentMediaCategory.Video
        mediaType.startsWith("audio/") -> AttachmentMediaCategory.Audio
        mediaType.startsWith("application/") || mediaType.startsWith("text/") -> AttachmentMediaCategory.Document
        else -> AttachmentMediaCategory.Unknown
    }
}

fun getAttachmentLabel(data: ChatAttachment): String {
    if (data.kind == ChatAttachmentKind.SourceDocument) {
        return data.title ?: data.filename ?: "Source"
    }
    val category = getMediaCategory(data)
    return data.filename ?: if (category == AttachmentMediaCategory.Image) "Image" else "Attachment"
}
