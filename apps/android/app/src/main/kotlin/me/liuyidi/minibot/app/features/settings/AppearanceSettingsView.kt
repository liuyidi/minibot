package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.DarkMode
import androidx.compose.material.icons.outlined.LightMode
import androidx.compose.material.icons.outlined.PhoneAndroid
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
fun AppearanceSettingsView(appModel: AppModel, onBack: () -> Unit) {
    val brand = LocalBrand.current
    val prefs = appModel.preferences
    val language by prefs.language.collectAsState()
    val appearance by prefs.appearance.collectAsState()
    val zh = language != "en"
    val options = listOf(
        Triple("system", if (zh) "跟随系统" else "System", if (zh) "与系统外观保持一致" else "Match system appearance") to Icons.Outlined.PhoneAndroid,
        Triple("light", if (zh) "浅色" else "Light", if (zh) "始终使用浅色模式" else "Always use light mode") to Icons.Outlined.LightMode,
        Triple("dark", if (zh) "深色" else "Dark", if (zh) "始终使用深色模式" else "Always use dark mode") to Icons.Outlined.DarkMode,
    )

    NestedScaffold(
        title = if (zh) "外观" else "Appearance",
        onBack = onBack,
    ) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text(
                if (zh) "选择应用的明暗外观。" else "Choose the app light/dark appearance.",
                color = brand.textSecondary,
                fontSize = 14.sp,
            )
            SettingsGroup {
                options.forEachIndexed { index, (meta, icon) ->
                    val (id, title, desc) = meta
                    SettingsSelectRow(
                        title = title,
                        subtitle = desc,
                        icon = icon,
                        selected = appearance == id,
                        showDivider = index < options.lastIndex,
                        onClick = { prefs.appearanceValue = id },
                    )
                }
            }
        }
    }
}
