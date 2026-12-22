package me.liuyidi.minibot.app.features.auth

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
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
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Code
import androidx.compose.material.icons.outlined.Language
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.services.MiniAuthClient

/** Light-only auth surface — mirrors iOS `LoginView` / RN `MiniLoginScreen`. */
@Composable
fun LoginView(appModel: AppModel) {
    val language by appModel.preferences.language.collectAsState()
    val zh = language != "en"
    val scope = rememberCoroutineScope()
    val context = LocalContext.current

    var modeRegister by remember { mutableStateOf(false) }
    var email by remember { mutableStateOf("") }
    var username by remember { mutableStateOf("") }
    var code by remember { mutableStateOf("") }
    var sentEmail by remember { mutableStateOf<String?>(null) }
    var debugCode by remember { mutableStateOf<String?>(null) }
    var cooldown by remember { mutableIntStateOf(0) }
    var errorText by remember { mutableStateOf("") }
    var loadingSend by remember { mutableStateOf(false) }
    var loadingVerify by remember { mutableStateOf(false) }
    var loadingDemo by remember { mutableStateOf(false) }

    val busy = loadingSend || loadingVerify || loadingDemo
    val canResend = cooldown == 0 && !loadingSend

    LaunchedEffect(cooldown) {
        if (cooldown <= 0) return@LaunchedEffect
        delay(1000)
        if (cooldown > 0) cooldown -= 1
    }

    fun normalizeEmail(raw: String) = raw.trim().lowercase()

    suspend fun startEmail() {
        if (modeRegister && username.trim().isEmpty()) {
            errorText = if (zh) "请输入用户名。" else "Username is required."
            return
        }
        val normalized = normalizeEmail(email)
        if (normalized.isEmpty()) {
            errorText = if (zh) "请输入邮箱。" else "Email is required."
            return
        }
        errorText = ""
        loadingSend = true
        try {
            val result = MiniAuthClient.startEmailLogin(appModel.preferences.authBaseUrlValue, normalized)
            sentEmail = result.email.ifEmpty { normalized }
            debugCode = result.debugCode
            cooldown = maxOf(result.resendAfterSeconds, 1)
            result.debugCode?.takeIf { it.isNotEmpty() }?.let { code = it }
        } catch (e: Exception) {
            errorText = e.message ?: "error"
        } finally {
            loadingSend = false
        }
    }

    suspend fun submit() {
        if (code.trim().isEmpty()) {
            startEmail()
            return
        }
        if (modeRegister && username.trim().isEmpty()) {
            errorText = if (zh) "请输入用户名。" else "Username is required."
            return
        }
        val normalized = normalizeEmail(email)
        if (normalized.isEmpty()) {
            errorText = if (zh) "请输入邮箱。" else "Email is required."
            return
        }
        errorText = ""
        loadingVerify = true
        try {
            val response = MiniAuthClient.verifyEmailLogin(
                baseUrl = appModel.preferences.authBaseUrlValue,
                email = normalized,
                code = code,
                username = if (modeRegister) username else null,
            )
            appModel.applyAuthResponse(response)
        } catch (e: Exception) {
            errorText = e.message ?: "error"
        } finally {
            loadingVerify = false
        }
    }

    suspend fun runDemo() {
        errorText = ""
        loadingDemo = true
        try {
            val response = MiniAuthClient.demoLogin(appModel.preferences.authBaseUrlValue)
            appModel.applyAuthResponse(response, asGuest = true)
        } catch (e: Exception) {
            errorText = e.message ?: "error"
        } finally {
            loadingDemo = false
        }
    }

    val actionLabel = when {
        loadingVerify -> if (zh) "登录中..." else "Continuing..."
        loadingSend -> if (zh) "发送中..." else "Sending..."
        else -> if (zh) "继续" else "Continue"
    }

    Box(Modifier.fillMaxSize().background(Color.White)) {
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .padding(top = 72.dp, bottom = 24.dp),
        ) {
            Text("Minibot", color = Color(0xFF666666), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            Spacer(Modifier.height(8.dp))
            Text(
                if (modeRegister) {
                    if (zh) "创建你的 Minibot 账号" else "Create your Minibot account"
                } else {
                    if (zh) "欢迎回来" else "Welcome back"
                },
                color = Color(0xFF080808),
                fontSize = 28.sp,
                fontWeight = FontWeight.Bold,
            )
            Spacer(Modifier.height(28.dp))

            ProviderStub(
                title = if (zh) "使用 Google 继续" else "Continue with Google",
                badge = if (zh) "暂未接入" else "Soon",
                leading = { Icon(Icons.Outlined.Language, null, tint = Color(0xFF333333), modifier = Modifier.size(18.dp)) },
            )
            Spacer(Modifier.height(10.dp))
            ProviderStub(
                title = if (zh) "使用 GitHub 继续" else "Continue with GitHub",
                badge = if (zh) "暂未接入" else "Soon",
                leading = { Icon(Icons.Outlined.Code, null, tint = Color(0xFF333333), modifier = Modifier.size(18.dp)) },
            )
            Spacer(Modifier.height(20.dp))
            Text(
                if (zh) "或" else "or",
                color = Color(0xFF8A8A8A),
                fontSize = 13.sp,
                fontWeight = FontWeight.Medium,
                modifier = Modifier.align(Alignment.CenterHorizontally),
            )
            Spacer(Modifier.height(16.dp))

            if (errorText.isNotEmpty()) {
                Text(
                    errorText,
                    color = Color(0xFFB42318),
                    fontSize = 14.sp,
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color(0xFFFFF1F0))
                        .padding(12.dp),
                )
                Spacer(Modifier.height(14.dp))
            }

            if (modeRegister) {
                AuthField(
                    label = if (zh) "用户名" else "Username",
                    placeholder = if (zh) "请输入用户名" else "Enter a username",
                    value = username,
                    onChange = { username = it },
                    enabled = !busy,
                )
                Spacer(Modifier.height(12.dp))
            }
            AuthField(
                label = if (zh) "邮箱" else "Email",
                placeholder = if (zh) "请输入邮箱" else "Enter your email",
                value = email,
                onChange = { email = it },
                keyboard = KeyboardType.Email,
                enabled = !busy,
            )
            if (sentEmail != null) {
                Spacer(Modifier.height(12.dp))
                AuthField(
                    label = if (zh) "验证码" else "Code",
                    placeholder = if (zh) "输入验证码" else "Enter code",
                    value = code,
                    onChange = { code = it },
                    keyboard = KeyboardType.Number,
                    hint = if (zh) "验证码已发送至 $sentEmail" else "Code sent to $sentEmail",
                    enabled = !busy,
                )
                if (!debugCode.isNullOrEmpty()) {
                    Spacer(Modifier.height(8.dp))
                    Text(
                        if (zh) "调试验证码：$debugCode" else "Debug code: $debugCode",
                        color = Color(0xFF8A8A8A),
                        fontSize = 12.sp,
                    )
                }
            }

            Spacer(Modifier.height(4.dp))
            Row(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(Color(0xFF080808))
                    .clickable(enabled = !busy) { scope.launch { submit() } }
                    .padding(vertical = 14.dp),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (busy) {
                    CircularProgressIndicator(
                        color = Color.White,
                        strokeWidth = 2.dp,
                        modifier = Modifier.padding(end = 8.dp).size(18.dp),
                    )
                }
                Text(actionLabel, color = Color.White, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
            }

            Spacer(Modifier.height(20.dp))
            if (sentEmail != null) {
                Row {
                    Text(if (zh) "没收到验证码？" else "Didn't receive a code?", color = Color(0xFF666666), fontSize = 14.sp)
                    Text(
                        if (cooldown > 0) {
                            if (zh) "重新发送 (${cooldown}s)" else "Resend (${cooldown}s)"
                        } else {
                            if (zh) "重新发送" else "Resend"
                        },
                        color = if (canResend) Color(0xFF080808) else Color(0xFFA8A8A8),
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 14.sp,
                        modifier = Modifier.clickable(enabled = canResend) { scope.launch { startEmail() } },
                    )
                }
            } else {
                Column {
                    Row {
                        Text(
                            if (modeRegister) {
                                if (zh) "已有账号？" else "Already have an account?"
                            } else {
                                if (zh) "还没有账号？" else "No account yet?"
                            },
                            color = Color(0xFF666666),
                            fontSize = 14.sp,
                        )
                        Text(
                            if (modeRegister) (if (zh) "登录" else "Sign in") else (if (zh) "创建账号" else "Create one"),
                            color = Color(0xFF080808),
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 14.sp,
                            modifier = Modifier.clickable {
                                modeRegister = !modeRegister
                                errorText = ""
                                sentEmail = null
                                code = ""
                                debugCode = null
                            },
                        )
                    }
                    if (!modeRegister) {
                        Spacer(Modifier.height(10.dp))
                        Text(
                            if (zh) "Demo 账号登录" else "Demo account login",
                            color = Color(0xFF080808),
                            fontWeight = FontWeight.SemiBold,
                            fontSize = 14.sp,
                            modifier = Modifier.clickable(enabled = !busy) { scope.launch { runDemo() } },
                        )
                    }
                }
            }

            Spacer(Modifier.height(40.dp))
            Text("Powered by mini-auth", color = Color(0xFF8A8A8A), fontSize = 12.sp)
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Text(
                    if (zh) "隐私政策" else "Privacy",
                    color = Color(0xFF666666),
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier.clickable {
                        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://auth.liuyidi.me/privacy")))
                    },
                )
                Text(
                    if (zh) "服务条款" else "Terms",
                    color = Color(0xFF666666),
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Medium,
                    modifier = Modifier.clickable {
                        context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://auth.liuyidi.me/terms")))
                    },
                )
            }
        }

        Row(
            Modifier.align(Alignment.TopEnd).padding(top = 16.dp, end = 20.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                "中",
                fontSize = 14.sp,
                fontWeight = if (zh) FontWeight.Bold else FontWeight.Normal,
                color = if (zh) Color(0xFF080808) else Color(0xFF8A8A8A),
                modifier = Modifier.clickable { appModel.preferences.languageValue = "zh" },
            )
            Text("/", color = Color(0xFFA8A8A8), fontSize = 14.sp, modifier = Modifier.padding(horizontal = 6.dp))
            Text(
                "EN",
                fontSize = 14.sp,
                fontWeight = if (zh) FontWeight.Normal else FontWeight.Bold,
                color = if (zh) Color(0xFF8A8A8A) else Color(0xFF080808),
                modifier = Modifier.clickable { appModel.preferences.languageValue = "en" },
            )
        }
    }
}

@Composable
private fun ProviderStub(
    title: String,
    badge: String,
    leading: @Composable () -> Unit,
) {
    Row(
        Modifier
            .fillMaxWidth()
            .alpha(0.85f)
            .clip(RoundedCornerShape(12.dp))
            .background(Color(0xFFF5F5F5))
            .border(0.5.dp, Color(0xFFDEDEDE), RoundedCornerShape(12.dp))
            .padding(horizontal = 14.dp, vertical = 13.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        leading()
        Spacer(Modifier.size(10.dp))
        Text(title, color = Color(0xFF333333), fontWeight = FontWeight.SemiBold, fontSize = 15.sp, modifier = Modifier.weight(1f))
        Text(badge, color = Color(0xFF8A8A8A), fontSize = 12.sp)
    }
}

@Composable
private fun AuthField(
    label: String,
    placeholder: String,
    value: String,
    onChange: (String) -> Unit,
    keyboard: KeyboardType = KeyboardType.Text,
    hint: String? = null,
    enabled: Boolean = true,
) {
    Column {
        Text(label, color = Color(0xFF666666), fontSize = 13.sp, fontWeight = FontWeight.Medium)
        if (hint != null) {
            Spacer(Modifier.height(6.dp))
            Text(hint, color = Color(0xFF8A8A8A), fontSize = 12.sp)
        }
        Spacer(Modifier.height(6.dp))
        BasicTextField(
            value = value,
            onValueChange = onChange,
            enabled = enabled,
            singleLine = true,
            keyboardOptions = KeyboardOptions(keyboardType = keyboard),
            textStyle = TextStyle(color = Color(0xFF080808), fontSize = 16.sp),
            cursorBrush = SolidColor(Color(0xFF080808)),
            decorationBox = { inner ->
                Box(
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(10.dp))
                        .background(Color(0xFFF5F5F5))
                        .border(0.5.dp, Color(0xFFA8A8A8).copy(alpha = 0.45f), RoundedCornerShape(10.dp))
                        .padding(horizontal = 14.dp, vertical = 12.dp),
                ) {
                    if (value.isEmpty()) {
                        Text(placeholder, color = Color(0xFFA8A8A8), fontSize = 16.sp)
                    }
                    inner()
                }
            },
            modifier = Modifier.fillMaxWidth(),
        )
    }
}
