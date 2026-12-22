package me.liuyidi.minibot.app

import android.app.Application
import me.liuyidi.minibot.app.services.AppModel
import me.liuyidi.minibot.app.services.PreferencesStore

class MinibotApplication : Application() {
    lateinit var preferences: PreferencesStore
        private set
    lateinit var appModel: AppModel
        private set

    override fun onCreate() {
        super.onCreate()
        preferences = PreferencesStore(this)
        appModel = AppModel(preferences)
    }
}
