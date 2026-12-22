package me.liuyidi.minibot.app.features.sessions

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Add
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.theme.NestedScaffold
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import kotlinx.coroutines.launch
import me.liuyidi.minibot.app.features.chat.ChatView
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.client.ConnectionStatus
import me.liuyidi.minibot.client.SessionSummary
import java.net.URLDecoder
import java.net.URLEncoder
import java.nio.charset.StandardCharsets

@Composable
fun SessionsNavHost(appModel: AppModel) {
    val nav = rememberNavController()
    NavHost(nav, startDestination = "sessions") {
        composable("sessions") {
            SessionsView(
                appModel = appModel,
                onOpenSession = { session ->
                    val key = URLEncoder.encode(session.key, StandardCharsets.UTF_8.toString())
                    val title = URLEncoder.encode(session.title, StandardCharsets.UTF_8.toString())
                    nav.navigate("chat/$key?title=$title")
                },
            )
        }
        composable(
            route = "chat/{key}?title={title}",
            arguments = listOf(
                navArgument("key") { type = NavType.StringType },
                navArgument("title") { type = NavType.StringType; defaultValue = "" },
            ),
        ) { entry ->
            val key = URLDecoder.decode(entry.arguments?.getString("key").orEmpty(), StandardCharsets.UTF_8.toString())
            val title = URLDecoder.decode(entry.arguments?.getString("title").orEmpty(), StandardCharsets.UTF_8.toString())
            val session = SessionSummary(id = key.substringAfter(':'), key = key, title = title)
            ChatView(appModel = appModel, session = session, onBack = { nav.popBackStack() })
        }
    }
}

@Composable
fun SessionsView(
    appModel: AppModel,
    onOpenSession: (SessionSummary) -> Unit,
) {
    val brand = LocalBrand.current
    val sessions by appModel.sessions.collectAsState()
    val lastError by appModel.lastError.collectAsState()
    val status by appModel.connectionStatus.collectAsState()
    val busy by appModel.isBusy.collectAsState()
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"
    val scope = rememberCoroutineScope()

    NestedScaffold(
        title = if (zh) "对话" else "Chat",
        navigationIcon = {
            Row(
                Modifier.padding(start = 12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(
                    Modifier
                        .size(8.dp)
                        .clip(CircleShape)
                        .background(statusColor(status, brand)),
                )
                Spacer(Modifier.width(6.dp))
                Text(statusLabel(status, zh), color = brand.textSecondary, fontSize = 12.sp, fontWeight = FontWeight.Medium)
            }
        },
        actions = {
            IconButton(
                enabled = !busy,
                onClick = {
                    scope.launch {
                        runCatching { appModel.createSession() }
                            .onFailure { appModel.setLastError(it.message) }
                    }
                },
            ) {
                Icon(Icons.Outlined.Add, contentDescription = null, tint = brand.primary)
            }
        },
    ) { padding ->
        LazyColumn(Modifier.fillMaxSize().padding(padding)) {
            lastError?.let { err ->
                item {
                    Text(
                        err,
                        color = brand.red,
                        fontSize = 13.sp,
                        modifier = Modifier.padding(16.dp),
                    )
                }
            }
            items(sessions, key = { it.key }) { session ->
                Column(
                    Modifier
                        .fillMaxWidth()
                        .clickable { onOpenSession(session) }
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                ) {
                    Text(
                        session.title.ifEmpty { if (zh) "未命名会话" else "Untitled" },
                        color = brand.heading,
                        fontSize = 16.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                    if (session.preview.isNotEmpty()) {
                        Text(
                            session.preview,
                            color = brand.textSecondary,
                            fontSize = 14.sp,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                        )
                    }
                }
            }
        }
    }
}

private fun statusLabel(status: ConnectionStatus, zh: Boolean): String = when (status) {
    ConnectionStatus.OPEN -> if (zh) "已连接" else "Connected"
    ConnectionStatus.CONNECTING -> if (zh) "连接中" else "Connecting"
    ConnectionStatus.RECONNECTING -> if (zh) "重连中" else "Reconnecting"
    ConnectionStatus.ERROR -> if (zh) "错误" else "Error"
    ConnectionStatus.CLOSED -> if (zh) "已断开" else "Closed"
    ConnectionStatus.IDLE -> if (zh) "空闲" else "Idle"
}

private fun statusColor(status: ConnectionStatus, brand: me.liuyidi.minibot.app.theme.BrandPalette) = when (status) {
    ConnectionStatus.OPEN -> brand.green
    ConnectionStatus.CONNECTING, ConnectionStatus.RECONNECTING -> brand.yellow
    ConnectionStatus.ERROR -> brand.red
    else -> brand.gray
}
