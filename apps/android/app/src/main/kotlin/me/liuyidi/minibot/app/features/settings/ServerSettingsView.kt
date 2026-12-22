package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.ArrowBack
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold
import me.liuyidi.minibot.app.theme.ThemePack
import me.liuyidi.minibot.client.ConnectionStatus

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ServerSettingsView(appModel: AppModel, onBack: () -> Unit) {
    val brand = LocalBrand.current
    val prefs = appModel.preferences
    val language by prefs.language.collectAsState()
    val zh = language != "en"
    val status by appModel.connectionStatus.collectAsState()
    val bootstrapped by appModel.bootstrapped.collectAsState()
    val lastError by appModel.lastError.collectAsState()
    val scope = rememberCoroutineScope()
    var busy by remember { mutableStateOf(false) }
    var baseUrl by remember { mutableStateOf(prefs.baseUrlValue) }
    var authBase by remember { mutableStateOf(prefs.authBaseUrlValue) }
    var secret by remember { mutableStateOf(prefs.gatewaySecretValue) }
    var accessToken by remember { mutableStateOf(prefs.accessTokenValue) }

    NestedScaffold(
        title = if (zh) "服务器" else "Server",
        onBack = onBack,
    ) { padding ->
        Column(Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(20.dp)) {
            SettingsGroup("Gateway") {
                Column(Modifier.padding(14.dp), verticalArrangement = androidx.compose.foundation.layout.Arrangement.spacedBy(10.dp)) {
                    OutlinedTextField(baseUrl, { baseUrl = it }, label = { Text("Base URL") }, modifier = Modifier.fillMaxWidth(), singleLine = true)
                    OutlinedTextField(authBase, { authBase = it }, label = { Text(if (zh) "Auth Base URL（mini-auth）" else "Auth Base URL") }, modifier = Modifier.fillMaxWidth(), singleLine = true)
                    OutlinedTextField(secret, { secret = it }, label = { Text(if (zh) "Gateway secret（可选）" else "Gateway secret") }, modifier = Modifier.fillMaxWidth(), singleLine = true)
                    OutlinedTextField(accessToken, { accessToken = it }, label = { Text("Access Token") }, modifier = Modifier.fillMaxWidth(), singleLine = true)
                }
            }
            Spacer(Modifier.height(16.dp))
            SettingsGroup(if (zh) "状态" else "Status") {
                SettingsNavRow(if (zh) "连接" else "Connection", when (status) {
                    ConnectionStatus.OPEN -> if (zh) "已连接" else "Connected"
                    ConnectionStatus.CONNECTING -> if (zh) "连接中" else "Connecting"
                    ConnectionStatus.RECONNECTING -> if (zh) "重连中" else "Reconnecting"
                    ConnectionStatus.ERROR -> if (zh) "错误" else "Error"
                    ConnectionStatus.CLOSED -> if (zh) "已断开" else "Closed"
                    ConnectionStatus.IDLE -> if (zh) "空闲" else "Idle"
                }, showDivider = true) {}
                SettingsNavRow("Bootstrap", if (bootstrapped) (if (zh) "已就绪" else "Ready") else (if (zh) "未就绪" else "Not ready"), showDivider = lastError == null) {}
                lastError?.let {
                    Text(it, color = brand.red, fontSize = 13.sp, modifier = Modifier.padding(14.dp))
                }
            }
            Spacer(Modifier.height(16.dp))
            Button(
                enabled = !busy,
                onClick = {
                    scope.launch {
                        busy = true
                        prefs.baseUrlValue = baseUrl.trim()
                        prefs.authBaseUrlValue = authBase.trim()
                        prefs.gatewaySecretValue = secret
                        prefs.accessTokenValue = accessToken
                        appModel.rebuildClient()
                        appModel.ensureReady()
                        busy = false
                    }
                },
                colors = ButtonDefaults.buttonColors(containerColor = brand.primary, contentColor = brand.onPrimary),
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
            ) {
                Text(if (busy) (if (zh) "连接中…" else "Connecting…") else (if (zh) "保存并重连" else "Save & reconnect"), fontWeight = FontWeight.SemiBold)
            }
            Spacer(Modifier.height(12.dp))
            Text(
                if (zh) "推荐用「账号」页登录 mini-auth。本地调试：模拟器用 http://10.0.2.2:8766，真机用局域网 IP。"
                else "Prefer mini-auth login. Emulator local: http://10.0.2.2:8766; device: LAN IP.",
                color = brand.textSecondary,
                fontSize = 13.sp,
            )
        }
    }
}
