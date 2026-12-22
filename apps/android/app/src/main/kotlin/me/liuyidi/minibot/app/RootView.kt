package me.liuyidi.minibot.app

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import me.liuyidi.minibot.app.features.auth.LoginView
import me.liuyidi.minibot.app.features.chat.aielements.AIElementsGallery
import me.liuyidi.minibot.app.features.sessions.SessionsNavHost
import me.liuyidi.minibot.app.features.settings.SettingsNavHost
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.MainTab
import me.liuyidi.minibot.app.theme.MainTabBar

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RootView(
    appModel: AppModel,
    openAttachmentsPreview: Boolean = false,
    onAttachmentsPreviewConsumed: () -> Unit = {},
) {
    val brand = LocalBrand.current
    val accessToken by appModel.preferences.accessToken.collectAsState()
    val gatewaySecret by appModel.preferences.gatewaySecret.collectAsState()
    val needsLogin = accessToken.isEmpty() && gatewaySecret.isEmpty()
    val language by appModel.preferences.language.collectAsState()
    val isZh = language != "en"
    val showPreview by appModel.showAttachmentsPreview.collectAsState()
    var tab by remember { mutableStateOf(MainTab.Chat) }

    LaunchedEffect(openAttachmentsPreview) {
        if (openAttachmentsPreview) {
            appModel.setShowAttachmentsPreview(true)
            onAttachmentsPreviewConsumed()
        }
    }

    if (needsLogin) {
        LoginView(appModel)
        return
    }

    LaunchedEffect(Unit) { appModel.ensureReady() }

    Scaffold(
        containerColor = brand.background,
        bottomBar = {
            MainTabBar(
                selection = tab,
                onSelect = { tab = it },
                isZh = isZh,
            )
        },
    ) { padding ->
        Box(Modifier.fillMaxSize().padding(padding).background(brand.background)) {
            when (tab) {
                MainTab.Chat -> SessionsNavHost(appModel)
                MainTab.Me -> SettingsNavHost(appModel)
            }
        }
    }

    if (showPreview) {
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { appModel.setShowAttachmentsPreview(false) },
            sheetState = sheetState,
            containerColor = brand.background,
        ) {
            Column(Modifier.fillMaxSize()) {
                TextButton(onClick = { appModel.setShowAttachmentsPreview(false) }) {
                    Text(if (isZh) "完成" else "Done")
                }
                AIElementsGallery()
            }
        }
    }
}
