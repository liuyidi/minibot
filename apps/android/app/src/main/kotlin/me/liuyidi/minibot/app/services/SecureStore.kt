package me.liuyidi.minibot.app.services

import android.content.Context
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

/** Encrypted prefs for secrets — Android counterpart of iOS KeychainStore. */
class SecureStore(context: Context) {
    private val prefs = EncryptedSharedPreferences.create(
        context,
        "minibot_secure",
        MasterKey.Builder(context).setKeyScheme(MasterKey.KeyScheme.AES256_GCM).build(),
        EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
        EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM,
    )

    fun get(key: String): String? = prefs.getString(key, null)?.takeIf { it.isNotEmpty() }

    fun set(key: String, value: String) {
        prefs.edit().apply {
            if (value.isEmpty()) remove(key) else putString(key, value)
        }.apply()
    }
}
