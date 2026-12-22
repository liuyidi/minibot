package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Language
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
fun LanguageSettingsView(appModel: AppModel, onBack: () -> Unit) {
    val brand = LocalBrand.current
    val prefs = appModel.preferences
    val language by prefs.language.collectAsState()
    val zh = language != "en"

    NestedScaffold(
        title = if (zh) "语言" else "Language",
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
                if (zh) "选择界面语言。" else "Choose the interface language.",
                color = brand.textSecondary,
                fontSize = 14.sp,
            )
            SettingsGroup {
                SettingsSelectRow(
                    title = "简体中文",
                    icon = Icons.Outlined.Language,
                    selected = language == "zh",
                    onClick = { prefs.languageValue = "zh" },
                )
                SettingsSelectRow(
                    title = "English",
                    icon = Icons.Outlined.Language,
                    selected = language == "en",
                    showDivider = false,
                    onClick = { prefs.languageValue = "en" },
                )
            }
        }
    }
}
