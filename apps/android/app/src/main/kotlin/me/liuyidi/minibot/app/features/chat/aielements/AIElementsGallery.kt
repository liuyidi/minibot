package me.liuyidi.minibot.app.features.chat.aielements

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.theme.LocalBrand

/** Gallery for AI Elements chatbot ports (mirrors iOS AIElementsGallery). */
@Composable
fun AIElementsGallery() {
    val brand = LocalBrand.current
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(20.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("AI Elements", color = brand.heading, fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text(
            "Compose ports of conversation / message / reasoning / prompt / attachments primitives used by ChatView.",
            color = brand.textSecondary,
            fontSize = 14.sp,
        )
        listOf(
            "AEConversation" to "Scrollable conversation shell + empty state",
            "AEMessage" to "User / assistant message chrome + actions",
            "AEReasoning" to "Collapsible reasoning stream",
            "AEPromptInput" to "Composer with tools + submit/stop",
            "Attachments" to "Inline / grid attachment chips",
            "AEShimmer" to "Streaming placeholder shimmer",
            "AETooling" to "Tool call card placeholders",
            "AEMeta" to "Meta / latency badges",
        ).forEach { (title, subtitle) ->
            Column(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(brand.card)
                    .padding(14.dp),
            ) {
                Text(title, color = brand.heading, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                Text(subtitle, color = brand.textSecondary, fontSize = 13.sp)
            }
        }
    }
}
