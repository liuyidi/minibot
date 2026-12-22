package me.liuyidi.minibot.app.features.settings

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold
import me.liuyidi.minibot.app.theme.ThemePack

/** Mirrors iOS `ThemePackSettingsView`: intro copy + 2-column bordered cards. */
@Composable
fun ThemePackSettingsView(appModel: AppModel, onBack: () -> Unit) {
    val brand = LocalBrand.current
    val prefs = appModel.preferences
    val language by prefs.language.collectAsState()
    val themePack by prefs.themePack.collectAsState()
    val zh = language != "en"

    NestedScaffold(
        title = if (zh) "主题" else "Theme",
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
                if (zh) "选择界面主题包（对齐 RN brand / claude / codex）。"
                else "Choose a UI theme pack.",
                color = brand.textSecondary,
                fontSize = 14.sp,
            )

            val packs = ThemePack.entries
            packs.chunked(2).forEach { row ->
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    row.forEach { pack ->
                        val selected = themePack == pack.id
                        ThemePackCard(
                            pack = pack,
                            selected = selected,
                            modifier = Modifier.weight(1f),
                            onClick = { prefs.themePackValue = pack.id },
                        )
                    }
                    if (row.size == 1) {
                        Spacer(Modifier.weight(1f))
                    }
                }
            }
        }
    }
}

@Composable
private fun ThemePackCard(
    pack: ThemePack,
    selected: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val brand = LocalBrand.current
    Column(
        modifier
            .clip(RoundedCornerShape(16.dp))
            .background(brand.card)
            .border(
                width = if (selected) 2.dp else 0.5.dp,
                color = if (selected) brand.primary else brand.border,
                shape = RoundedCornerShape(16.dp),
            )
            .clickable(onClick = onClick)
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            pack.swatches.forEach { color ->
                Spacer(
                    Modifier
                        .size(18.dp)
                        .clip(CircleShape)
                        .background(color)
                        .border(0.5.dp, brand.border, CircleShape),
                )
            }
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                pack.displayNameZh,
                color = brand.text,
                fontSize = 16.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f),
            )
            if (selected) {
                Icon(
                    Icons.Filled.CheckCircle,
                    contentDescription = null,
                    tint = brand.primary,
                    modifier = Modifier.size(20.dp),
                )
            }
        }
        Text(
            pack.descriptionZh,
            color = brand.textSecondary,
            fontSize = 12.sp,
            maxLines = 2,
        )
    }
}
