package me.liuyidi.minibot.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import me.liuyidi.minibot.app.theme.MinibotTheme
import me.liuyidi.minibot.app.theme.ThemePack

class MainActivity : ComponentActivity() {
    private var deepLinkHost by mutableStateOf<String?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        deepLinkHost = intent?.data?.host
        enableEdgeToEdge()
        val app = application as MinibotApplication
        setContent {
            val prefs = app.preferences
            val appearance by prefs.appearance.collectAsState()
            val themePackId by prefs.themePack.collectAsState()
            val dark = when (appearance) {
                "light" -> false
                "dark" -> true
                else -> isSystemInDarkTheme()
            }
            val pack = ThemePack.fromId(themePackId)
            MinibotTheme(darkTheme = dark, pack = pack) {
                RootView(
                    appModel = app.appModel,
                    openAttachmentsPreview = deepLinkHost == "attachments-preview",
                    onAttachmentsPreviewConsumed = { deepLinkHost = null },
                )
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        deepLinkHost = intent.data?.host
    }
}
