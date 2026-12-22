package me.liuyidi.minibot.app.theme

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ChatBubbleOutline
import androidx.compose.material.icons.outlined.PersonOutline
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Matches iOS / RN tabs: card background, hairline border, gray idle / near-black active. */
enum class MainTab(val titleZh: String, val titleEn: String, val icon: ImageVector) {
    Chat("对话", "Chat", Icons.Outlined.ChatBubbleOutline),
    Me("我的", "Me", Icons.Outlined.PersonOutline),
}

@Composable
fun MainTabBar(
    selection: MainTab,
    onSelect: (MainTab) -> Unit,
    isZh: Boolean,
    modifier: Modifier = Modifier,
) {
    val brand = LocalBrand.current
    Column(modifier = modifier.fillMaxWidth().background(brand.card).navigationBarsPadding()) {
        Box(Modifier.fillMaxWidth().height(0.5.dp).background(brand.border))
        Row(
            Modifier.fillMaxWidth().padding(top = 8.dp, bottom = 4.dp),
            horizontalArrangement = Arrangement.SpaceEvenly,
        ) {
            MainTab.entries.forEach { tab ->
                val selected = selection == tab
                val tint = if (selected) brand.tabIconSelected else brand.tabIconDefault
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clickable { onSelect(tab) }
                        .padding(vertical = 4.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    Icon(
                        tab.icon,
                        contentDescription = null,
                        tint = tint,
                        modifier = Modifier.size(22.dp),
                    )
                    Text(
                        text = if (isZh) tab.titleZh else tab.titleEn,
                        color = tint,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                }
            }
        }
    }
}
