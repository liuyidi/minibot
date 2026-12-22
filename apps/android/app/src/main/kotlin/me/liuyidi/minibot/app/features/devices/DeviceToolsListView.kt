package me.liuyidi.minibot.app.features.devices

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold

@Composable
fun DeviceToolsListView(
    appModel: AppModel,
    onOpenTool: (String) -> Unit,
    onBack: (() -> Unit)? = null,
) {
    val brand = LocalBrand.current
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"

    NestedScaffold(
        title = if (zh) "设备" else "Devices",
        onBack = onBack,
    ) { padding ->
        LazyColumn(Modifier.fillMaxSize().padding(padding)) {
            DeviceToolCategory.entries.forEach { category ->
                item {
                    Text(
                        category.title(zh),
                        color = brand.textSecondary,
                        fontSize = 13.sp,
                        fontWeight = FontWeight.Medium,
                        modifier = Modifier.padding(horizontal = 16.dp, vertical = 10.dp),
                    )
                }
                items(DeviceToolCatalog.tools(category)) { tool ->
                    Column(
                        Modifier
                            .fillMaxWidth()
                            .clickable { onOpenTool(tool.wireId) }
                            .padding(horizontal = 16.dp, vertical = 12.dp),
                    ) {
                        Text(tool.title(zh), color = brand.heading, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
                        Text(tool.subtitle(zh), color = brand.textSecondary, fontSize = 13.sp)
                    }
                    HorizontalDivider(color = brand.border, thickness = 0.5.dp, modifier = Modifier.padding(start = 16.dp))
                }
            }
        }
    }
}
