package me.liuyidi.minibot.app.features.devices

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.theme.LocalBrand
import me.liuyidi.minibot.app.theme.NestedScaffold

@Composable
fun DeviceToolDetailView(
    appModel: AppModel,
    toolId: String,
    onBack: () -> Unit,
) {
    val brand = LocalBrand.current
    val context = LocalContext.current
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"
    val tool = DeviceToolCatalog.tool(toolId)
    var status by remember { mutableStateOf("") }

    NestedScaffold(
        title = tool?.title(zh) ?: toolId,
        onBack = onBack,
    ) { padding ->
        Column(
            Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(20.dp),
        ) {
            if (tool == null) {
                Text(if (zh) "未找到能力" else "Tool not found", color = brand.red)
                return@Column
            }
            Text(tool.subtitle(zh), color = brand.textSecondary, fontSize = 15.sp)
            Spacer(Modifier.height(12.dp))
            Text(if (zh) "权限说明" else "Permissions", color = brand.heading, fontWeight = FontWeight.SemiBold)
            Text(tool.permissionNote(zh), color = brand.textSecondary, fontSize = 13.sp)
            Spacer(Modifier.height(12.dp))
            Text(if (zh) "典型场景" else "Examples", color = brand.heading, fontWeight = FontWeight.SemiBold)
            Text(tool.examples(zh), color = brand.textSecondary, fontSize = 13.sp)
            if (tool.requiresDevice) {
                Spacer(Modifier.height(8.dp))
                Text(if (zh) "建议真机试用" else "Prefer a physical device", color = brand.yellow, fontSize = 13.sp)
            }
            Spacer(Modifier.height(20.dp))
            Button(
                onClick = {
                    status = tryTool(context, tool.id, zh)
                },
                colors = ButtonDefaults.buttonColors(containerColor = brand.primary, contentColor = brand.onPrimary),
                shape = RoundedCornerShape(12.dp),
                modifier = Modifier.fillMaxWidth(),
            ) {
                Text(if (zh) "试用" else "Try", fontWeight = FontWeight.SemiBold)
            }
            if (status.isNotEmpty()) {
                Spacer(Modifier.height(12.dp))
                Text(status, color = brand.text, fontSize = 14.sp)
            }
        }
    }
}

private fun tryTool(context: Context, id: DeviceToolID, zh: Boolean): String {
    return when (id) {
        DeviceToolID.Haptics -> {
            vibrate(context)
            if (zh) "已触发震动" else "Vibrated"
        }
        DeviceToolID.Pasteboard -> {
            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            cm.setPrimaryClip(ClipData.newPlainText("minibot", "hello from minibot"))
            if (zh) "已写入剪贴板：hello from minibot" else "Copied: hello from minibot"
        }
        DeviceToolID.Share -> {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, "Minibot")
            }
            context.startActivity(Intent.createChooser(intent, if (zh) "分享" else "Share"))
            if (zh) "已打开系统分享" else "Opened share sheet"
        }
        DeviceToolID.DeepLink -> {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://bot.liuyidi.me")))
            if (zh) "已打开 bot.liuyidi.me" else "Opened bot.liuyidi.me"
        }
        DeviceToolID.PhoneSms -> {
            context.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:")))
            if (zh) "已打开拨号盘" else "Opened dialer"
        }
        DeviceToolID.Maps -> {
            context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=Minibot")))
            if (zh) "已唤起地图" else "Opened maps"
        }
        DeviceToolID.LocalStorage -> {
            val prefs = context.getSharedPreferences("minibot_device_demo", Context.MODE_PRIVATE)
            prefs.edit().putLong("last_try", System.currentTimeMillis()).apply()
            if (zh) "已写入 SharedPreferences" else "Wrote SharedPreferences"
        }
        DeviceToolID.Keychain -> {
            if (zh) "见 SecureStore（EncryptedSharedPreferences）" else "See SecureStore (EncryptedSharedPreferences)"
        }
        DeviceToolID.Network -> {
            if (zh) "Gateway WS/HTTP 见对话 Tab" else "Gateway WS/HTTP is on Chat tab"
        }
        else -> if (zh) "该能力需额外权限或 SDK，当前为目录占位试用。" else "Needs extra permission/SDK; catalog placeholder."
    }
}

@Suppress("DEPRECATION")
private fun vibrate(context: Context) {
    if (Build.VERSION.SDK_INT >= 31) {
        val vm = context.getSystemService(VibratorManager::class.java)
        vm?.defaultVibrator?.vibrate(VibrationEffect.createOneShot(40, VibrationEffect.DEFAULT_AMPLITUDE))
    } else {
        val v = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        if (Build.VERSION.SDK_INT >= 26) {
            v.vibrate(VibrationEffect.createOneShot(40, VibrationEffect.DEFAULT_AMPLITUDE))
        } else {
            v.vibrate(40)
        }
    }
}
