package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.KeyboardArrowRight
import androidx.compose.material.icons.outlined.Build
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.outlined.Language
import androidx.compose.material.icons.outlined.Palette
import androidx.compose.material.icons.outlined.Person
import androidx.compose.material.icons.outlined.PhoneAndroid
import androidx.compose.material.icons.outlined.Style
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import kotlinx.coroutines.launch
import me.liuyidi.minibot.app.features.chat.aielements.AIElementsGallery
import me.liuyidi.minibot.app.features.devices.DeviceToolDetailView
import me.liuyidi.minibot.app.features.devices.DeviceToolsListView
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold
import me.liuyidi.minibot.client.ConnectionStatus

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsNavHost(appModel: AppModel) {
    val nav = rememberNavController()
    NavHost(nav, startDestination = "me") {
        composable("me") {
            SettingsView(
                appModel = appModel,
                onNavigate = { nav.navigate(it) },
            )
        }
        composable("profile") { ProfileSettingsView(appModel) { nav.popBackStack() } }
        composable("theme") { ThemePackSettingsView(appModel) { nav.popBackStack() } }
        composable("appearance") { AppearanceSettingsView(appModel) { nav.popBackStack() } }
        composable("language") { LanguageSettingsView(appModel) { nav.popBackStack() } }
        composable("account") { AccountSettingsView(appModel) { nav.popBackStack() } }
        composable("devices") { DevicesSettingsView(appModel) { nav.popBackStack() } }
        composable("about") { AboutSettingsView(appModel) { nav.popBackStack() } }
        composable("server") { ServerSettingsView(appModel) { nav.popBackStack() } }
        composable("developer") {
            DeveloperCenterView(
                appModel = appModel,
                onBack = { nav.popBackStack() },
                onOpenDevices = { nav.navigate("dev-devices") },
                onOpenAiElements = { nav.navigate("ai-elements") },
            )
        }
        composable("dev-devices") {
            DeviceToolsListView(
                appModel = appModel,
                onOpenTool = { id -> nav.navigate("dev-device/$id") },
                onBack = { nav.popBackStack() },
            )
        }
        composable("dev-device/{id}") { entry ->
            val id = entry.arguments?.getString("id").orEmpty()
            DeviceToolDetailView(
                appModel = appModel,
                toolId = id,
                onBack = { nav.popBackStack() },
            )
        }
        composable("ai-elements") {
            NestedScaffold(
                title = "AI Elements",
                onBack = { nav.popBackStack() },
            ) { padding ->
                Box(Modifier.padding(padding)) { AIElementsGallery() }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsView(
    appModel: AppModel,
    onNavigate: (String) -> Unit,
) {
    val brand = LocalBrand.current
    val prefs = appModel.preferences
    val language by prefs.language.collectAsState()
    val zh = language != "en"
    val status by appModel.connectionStatus.collectAsState()
    val scope = rememberCoroutineScope()
    var showLogout by remember { mutableStateOf(false) }

    // No TopAppBar — matches iOS Me screen (profile is the header).
    // Root Scaffold already applies status/nav insets; nested Scaffold must not add another top inset.
    Scaffold(
        containerColor = brand.background,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
    ) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 20.dp)
                .padding(top = 12.dp, bottom = 24.dp),
        ) {
            Row(
                Modifier
                    .fillMaxWidth()
                    .clickable { onNavigate("profile") }
                    .padding(vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(
                    Modifier
                        .size(64.dp)
                        .clip(CircleShape)
                        .background(brand.primary),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        prefs.profileInitial,
                        color = brand.onPrimary,
                        fontSize = 24.sp,
                        fontWeight = FontWeight.Bold,
                        textAlign = TextAlign.Center,
                    )
                }
                Spacer(Modifier.width(16.dp))
                Column(Modifier.weight(1f)) {
                    Text(prefs.displayName, color = brand.heading, fontSize = 24.sp, fontWeight = FontWeight.SemiBold)
                    Text(prefs.displayBio, color = brand.textSecondary, fontSize = 14.sp, maxLines = 2)
                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(top = 4.dp)) {
                        Box(
                            Modifier
                                .size(6.dp)
                                .clip(CircleShape)
                                .background(if (status == ConnectionStatus.OPEN) brand.green else brand.textSecondary),
                        )
                        Spacer(Modifier.width(6.dp))
                        Text(
                            when (status) {
                                ConnectionStatus.OPEN -> if (zh) "已连接" else "Connected"
                                ConnectionStatus.CONNECTING -> if (zh) "连接中" else "Connecting"
                                ConnectionStatus.RECONNECTING -> if (zh) "重连中" else "Reconnecting"
                                ConnectionStatus.ERROR -> if (zh) "错误" else "Error"
                                ConnectionStatus.CLOSED -> if (zh) "已断开" else "Closed"
                                ConnectionStatus.IDLE -> if (zh) "空闲" else "Idle"
                            },
                            color = brand.textSecondary,
                            fontSize = 13.sp,
                        )
                    }
                }
                Icon(
                    Icons.AutoMirrored.Outlined.KeyboardArrowRight,
                    contentDescription = null,
                    tint = brand.textSecondary,
                    modifier = Modifier.size(20.dp),
                )
            }

            Spacer(Modifier.height(28.dp))
            SettingsGroup(if (zh) "偏好" else "Preferences") {
                SettingsNavRow(if (zh) "主题" else "Theme", prefs.themePackLabel, Icons.Outlined.Style) { onNavigate("theme") }
                SettingsNavRow(if (zh) "外观" else "Appearance", prefs.appearanceLabel, Icons.Outlined.Palette) { onNavigate("appearance") }
                SettingsNavRow(if (zh) "语言" else "Language", prefs.languageLabel, Icons.Outlined.Language, showDivider = false) { onNavigate("language") }
            }
            Spacer(Modifier.height(28.dp))
            SettingsGroup(if (zh) "账号与数据" else "Account & data") {
                SettingsNavRow(if (zh) "账号" else "Account", prefs.accountHubValue, Icons.Outlined.Person) { onNavigate("account") }
                SettingsNavRow(if (zh) "设备管理" else "Devices", icon = Icons.Outlined.PhoneAndroid, showDivider = false) { onNavigate("devices") }
            }
            Spacer(Modifier.height(28.dp))
            SettingsGroup(if (zh) "关于" else "About") {
                SettingsNavRow(if (zh) "关于 Minibot" else "About Minibot", "v0.1.0", Icons.Outlined.Info) { onNavigate("about") }
                SettingsNavRow(if (zh) "开发者中心" else "Developer", icon = Icons.Outlined.Build, showDivider = false) { onNavigate("developer") }
            }
            Spacer(Modifier.height(24.dp))
            Text(
                if (zh) "退出登录" else "Log out",
                color = brand.red,
                fontWeight = FontWeight.SemiBold,
                fontSize = 16.sp,
                textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .clickable { showLogout = true }
                    .padding(vertical = 14.dp),
            )
        }
    }

    if (showLogout) {
        AlertDialog(
            onDismissRequest = { showLogout = false },
            title = { Text(if (zh) "退出登录" else "Log out") },
            text = { Text(if (zh) "确定退出当前账号？" else "Sign out of the current account?") },
            confirmButton = {
                TextButton(onClick = {
                    showLogout = false
                    scope.launch { appModel.logout() }
                }) { Text(if (zh) "退出登录" else "Log out", color = brand.red) }
            },
            dismissButton = {
                TextButton(onClick = { showLogout = false }) { Text(if (zh) "取消" else "Cancel") }
            },
        )
    }
}
