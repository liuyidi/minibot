package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.GridView
import androidx.compose.material.icons.outlined.Memory
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold

@Composable
fun DeveloperCenterView(
    appModel: AppModel,
    onBack: () -> Unit,
    onOpenDevices: () -> Unit,
    onOpenAiElements: () -> Unit,
) {
    val brand = LocalBrand.current
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"

    NestedScaffold(
        title = if (zh) "开发者中心" else "Developer",
        onBack = onBack,
    ) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(20.dp),
        ) {
            SettingsGroup {
                SettingsNavRow(
                    title = if (zh) "设备" else "Devices",
                    icon = Icons.Outlined.Memory,
                    onClick = onOpenDevices,
                )
                SettingsNavRow(
                    title = "AI Elements",
                    icon = Icons.Outlined.GridView,
                    showDivider = false,
                    onClick = onOpenAiElements,
                )
            }
            Spacer(Modifier.height(16.dp))
            Text(
                if (zh) "原生能力目录与 UI 组件预览，仅供开发调试。"
                else "Native capability catalog and UI component gallery for development.",
                color = brand.textSecondary,
                fontSize = 13.sp,
            )
        }
    }
}
