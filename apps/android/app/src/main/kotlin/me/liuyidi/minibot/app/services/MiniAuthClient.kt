package me.liuyidi.minibot.app.services

import android.os.Build
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.util.concurrent.TimeUnit

/** mini-auth IdP client — mirrors iOS MiniAuthClient (email OTP + demo). */
object MiniAuthClient {
    const val DEFAULT_BASE_URL = "https://auth.liuyidi.me"

    @Serializable
    data class AuthUser(
        val id: String,
        val email: String,
        val nickname: String,
        val bio: String? = null,
        @SerialName("avatar_url") val avatarUrl: String? = null,
        val phone: String? = null,
    )

    @Serializable
    data class TokenResponse(
        @SerialName("access_token") val accessToken: String,
        @SerialName("refresh_token") val refreshToken: String,
        @SerialName("token_type") val tokenType: String = "bearer",
        @SerialName("expires_in") val expiresIn: Int,
    )

    @Serializable
    data class AuthResponse(
        val user: AuthUser,
        val tokens: TokenResponse,
    )

    @Serializable
    data class EmailCodeStartResult(
        val email: String,
        @SerialName("expires_in") val expiresIn: Int? = null,
        @SerialName("resend_after_seconds") val resendAfterSeconds: Int = 60,
        @SerialName("debug_code") val debugCode: String? = null,
    )

    class AuthError(message: String) : Exception(message)

    private val json = Json { ignoreUnknownKeys = true; isLenient = true }
    private val client = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(20, TimeUnit.SECONDS)
        .build()
    private val jsonMedia = "application/json; charset=utf-8".toMediaType()

    suspend fun startEmailLogin(baseUrl: String, email: String): EmailCodeStartResult =
        postJson(baseUrl, "/api/v1/auth/email/start", mapOf("email" to email.trim().lowercase()))

    suspend fun verifyEmailLogin(
        baseUrl: String,
        email: String,
        code: String,
        username: String? = null,
    ): AuthResponse {
        val body = buildMap {
            put("email", email.trim().lowercase())
            put("code", code.trim())
            username?.trim()?.takeIf { it.isNotEmpty() }?.let { put("nickname", it) }
        }
        val response: AuthResponse = postJson(baseUrl, "/api/v1/auth/email/verify", body)
        if (response.tokens.accessToken.isEmpty() || response.tokens.refreshToken.isEmpty()) {
            throw AuthError("登录响应缺少 token")
        }
        return response
    }

    suspend fun demoLogin(baseUrl: String): AuthResponse {
        val response: AuthResponse = postJson(
            baseUrl,
            "/api/v1/auth/demo-login",
            mapOf("email" to "demo@mini-auth.dev", "nickname" to "demo"),
        )
        if (response.tokens.accessToken.isEmpty() || response.tokens.refreshToken.isEmpty()) {
            throw AuthError("Demo login response is missing tokens")
        }
        return response
    }

    suspend fun refresh(baseUrl: String, refreshToken: String): TokenResponse =
        postJson(baseUrl, "/api/v1/auth/refresh", mapOf("refresh_token" to refreshToken))

    suspend fun logout(baseUrl: String, refreshToken: String) {
        postRaw(baseUrl, "/api/v1/auth/logout", mapOf("refresh_token" to refreshToken))
    }

    private suspend inline fun <reified T> postJson(
        baseUrl: String,
        path: String,
        body: Map<String, String>,
    ): T = withContext(Dispatchers.IO) {
        val data = postRaw(baseUrl, path, body)
        runCatching { json.decodeFromString<T>(data) }
            .getOrElse { throw AuthError("无法解析响应") }
    }

    private fun postRaw(baseUrl: String, path: String, body: Map<String, String>): String {
        val base = baseUrl.trimEnd('/')
        val payload = json.encodeToString(body)
        val request = Request.Builder()
            .url("$base$path")
            .header("Content-Type", "application/json")
            .header("X-Device-Label", deviceLabel())
            .post(payload.toRequestBody(jsonMedia))
            .build()
        try {
            client.newCall(request).execute().use { response ->
                val text = response.body?.string().orEmpty()
                if (!response.isSuccessful) {
                    throw AuthError(parseDetail(text) ?: "请求失败 (${response.code})")
                }
                return text
            }
        } catch (e: AuthError) {
            throw e
        } catch (e: java.net.ConnectException) {
            throw AuthError(
                "无法连接认证服务（${e.message}）。模拟器若开了本机 VPN/TUN，请运行 apps/android/scripts/emu-auth-via-host.sh，或暂时关闭系统代理。",
            )
        } catch (e: java.io.IOException) {
            throw AuthError(e.message ?: "网络错误")
        }
    }

    private fun parseDetail(raw: String): String? {
        return runCatching {
            val obj = json.parseToJsonElement(raw) as? JsonObject ?: return raw
            obj["detail"]?.jsonPrimitive?.content
        }.getOrNull()
    }

    private fun deviceLabel(): String {
        val model = Build.MODEL?.trim().orEmpty()
        return model.ifEmpty { "Android" }.take(255)
    }
}
