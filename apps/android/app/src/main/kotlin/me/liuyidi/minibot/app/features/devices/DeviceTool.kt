package me.liuyidi.minibot.app.features.devices

enum class DeviceToolCategory(val id: String) {
    Hardware("hardware"),
    Media("media"),
    LocationMap("locationMap"),
    SystemPlatform("systemPlatform"),
    CommerceGrowth("commerceGrowth");

    fun title(zh: Boolean): String = when (this) {
        Hardware -> if (zh) "硬件外设" else "Hardware"
        Media -> if (zh) "媒体创作" else "Media"
        LocationMap -> if (zh) "位置与出行" else "Location & travel"
        SystemPlatform -> if (zh) "系统平台" else "System platform"
        CommerceGrowth -> if (zh) "增长与交易" else "Growth & commerce"
    }
}

enum class DeviceToolID {
    Camera, Flashlight, Microphone, Bluetooth, Nfc, Motion, Brightness, Haptics, Biometrics, Arkit,
    Photos, VideoCapture, LiveStream,
    Location, Maps, BackgroundLocation,
    Push, DeepLink, Share, Keychain, LocalStorage, BackgroundRefresh, LiveActivity, Pasteboard,
    Contacts, Calendar, Wallet, PhoneSms, Network,
    TrackingAtt, Payment, ThirdPartyLogin, HealthKit;
}

fun DeviceToolID.wireId(): String = when (this) {
    DeviceToolID.Camera -> "camera"
    DeviceToolID.Flashlight -> "flashlight"
    DeviceToolID.Microphone -> "microphone"
    DeviceToolID.Bluetooth -> "bluetooth"
    DeviceToolID.Nfc -> "nfc"
    DeviceToolID.Motion -> "motion"
    DeviceToolID.Brightness -> "brightness"
    DeviceToolID.Haptics -> "haptics"
    DeviceToolID.Biometrics -> "biometrics"
    DeviceToolID.Arkit -> "arkit"
    DeviceToolID.Photos -> "photos"
    DeviceToolID.VideoCapture -> "videoCapture"
    DeviceToolID.LiveStream -> "liveStream"
    DeviceToolID.Location -> "location"
    DeviceToolID.Maps -> "maps"
    DeviceToolID.BackgroundLocation -> "backgroundLocation"
    DeviceToolID.Push -> "push"
    DeviceToolID.DeepLink -> "deepLink"
    DeviceToolID.Share -> "share"
    DeviceToolID.Keychain -> "keychain"
    DeviceToolID.LocalStorage -> "localStorage"
    DeviceToolID.BackgroundRefresh -> "backgroundRefresh"
    DeviceToolID.LiveActivity -> "liveActivity"
    DeviceToolID.Pasteboard -> "pasteboard"
    DeviceToolID.Contacts -> "contacts"
    DeviceToolID.Calendar -> "calendar"
    DeviceToolID.Wallet -> "wallet"
    DeviceToolID.PhoneSms -> "phoneSms"
    DeviceToolID.Network -> "network"
    DeviceToolID.TrackingAtt -> "trackingATT"
    DeviceToolID.Payment -> "payment"
    DeviceToolID.ThirdPartyLogin -> "thirdPartyLogin"
    DeviceToolID.HealthKit -> "healthKit"
}

data class DeviceTool(
    val id: DeviceToolID,
    val category: DeviceToolCategory,
    val titleZh: String,
    val titleEn: String,
    val subtitleZh: String,
    val subtitleEn: String,
    val permissionNoteZh: String,
    val permissionNoteEn: String,
    val requiresDevice: Boolean,
    val examplesZh: String,
    val examplesEn: String,
) {
    fun title(zh: Boolean) = if (zh) titleZh else titleEn
    fun subtitle(zh: Boolean) = if (zh) subtitleZh else subtitleEn
    fun permissionNote(zh: Boolean) = if (zh) permissionNoteZh else permissionNoteEn
    fun examples(zh: Boolean) = if (zh) examplesZh else examplesEn
    val wireId: String get() = id.wireId()
}

object DeviceToolCatalog {
    val all: List<DeviceTool> = listOf(
        tool(DeviceToolID.Camera, DeviceToolCategory.Hardware, "摄像头", "Camera", "拍照、扫码、识图预览", "Photo, scan, vision preview", "CAMERA", "CAMERA", true, "小红书发笔记、扫码", "Post notes, QR scan"),
        tool(DeviceToolID.Flashlight, DeviceToolCategory.Hardware, "手电筒", "Flashlight", "后置 Torch 开关", "Rear LED torch toggle", "无需隐私弹窗；真机", "No prompt; device only", true, "夜间扫码补光", "Lighting for scan"),
        tool(DeviceToolID.Microphone, DeviceToolCategory.Hardware, "麦克风", "Microphone", "录音与语音输入", "Recording & voice input", "RECORD_AUDIO", "RECORD_AUDIO", true, "拍视频、语音搜索", "Video, voice search"),
        tool(DeviceToolID.Bluetooth, DeviceToolCategory.Hardware, "蓝牙", "Bluetooth", "BLE 扫描与连接", "BLE scan & connect", "BLUETOOTH", "BLUETOOTH", true, "耳机、外设", "Audio, peripherals"),
        tool(DeviceToolID.Nfc, DeviceToolCategory.Hardware, "NFC", "NFC", "读标签 / 门禁卡类", "Read tags / access cards", "NFC", "NFC", true, "门禁、票证", "Access, tickets"),
        tool(DeviceToolID.Motion, DeviceToolCategory.Hardware, "运动传感器", "Motion", "加速度计 / 陀螺仪 / 计步", "Accel / gyro / pedometer", "Activity recognition", "Activity recognition", true, "摇一摇、步数", "Shake, steps"),
        tool(DeviceToolID.Brightness, DeviceToolCategory.Hardware, "屏幕亮度", "Brightness", "读取 / 调节亮度", "Read / set brightness", "WRITE_SETTINGS", "WRITE_SETTINGS", false, "扫码页临时提亮", "Brighten for QR"),
        tool(DeviceToolID.Haptics, DeviceToolCategory.Hardware, "触觉反馈", "Haptics", "震动与触感", "Vibration & haptics", "VIBRATE", "VIBRATE", false, "下单成功反馈", "Order feedback"),
        tool(DeviceToolID.Biometrics, DeviceToolCategory.Hardware, "生物识别", "Biometrics", "指纹 / 面容", "Fingerprint / face", "USE_BIOMETRIC", "USE_BIOMETRIC", true, "支付确认", "Pay confirm"),
        tool(DeviceToolID.Arkit, DeviceToolCategory.Hardware, "AR / 深度", "AR / Depth", "ARCore 世界追踪", "ARCore tracking", "CAMERA + ARCore", "CAMERA + ARCore", true, "试妆/测量", "Try-on / measure"),
        tool(DeviceToolID.Photos, DeviceToolCategory.Media, "相册", "Photos", "选图 / 存图 / 视频", "Pick / save photos & video", "READ_MEDIA_*", "READ_MEDIA_*", false, "发笔记选图", "Posts"),
        tool(DeviceToolID.VideoCapture, DeviceToolCategory.Media, "视频拍摄", "Video capture", "录像与基础采集", "Video recording pipeline", "CAMERA + MIC", "CAMERA + MIC", true, "短视频", "Short video"),
        tool(DeviceToolID.LiveStream, DeviceToolCategory.Media, "直播推流", "Live streaming", "采集 + 推流", "Capture + ingest", "CAMERA/MIC + SDK", "CAMERA/MIC + SDK", true, "直播带货", "Live commerce"),
        tool(DeviceToolID.Location, DeviceToolCategory.LocationMap, "定位", "Location", "前台定位与航向", "Foreground location", "ACCESS_FINE_LOCATION", "ACCESS_FINE_LOCATION", false, "同城、附近门店", "Nearby"),
        tool(DeviceToolID.Maps, DeviceToolCategory.LocationMap, "地图", "Maps", "展示地图 / 唤起地图 App", "Show map / open maps", "定位可选", "Location optional", false, "酒店周边", "Hotels"),
        tool(DeviceToolID.BackgroundLocation, DeviceToolCategory.LocationMap, "后台定位", "Background location", "行程中持续定位", "Continuous location", "ACCESS_BACKGROUND_LOCATION", "ACCESS_BACKGROUND_LOCATION", true, "物流追踪", "Logistics"),
        tool(DeviceToolID.Push, DeviceToolCategory.SystemPlatform, "推送通知", "Push notifications", "FCM 权限、本地测试通知", "FCM permission & local test", "POST_NOTIFICATIONS", "POST_NOTIFICATIONS", false, "互动提醒", "Alerts"),
        tool(DeviceToolID.DeepLink, DeviceToolCategory.SystemPlatform, "深链 / App Link", "Deep link / App Link", "打开 URL、回流落地页", "Open URLs & return paths", "intent-filter / App Links", "intent-filter / App Links", false, "分享回流", "Share return"),
        tool(DeviceToolID.Share, DeviceToolCategory.SystemPlatform, "系统分享", "Share sheet", "ACTION_SEND", "ACTION_SEND", "无需额外权限", "No extra permission", false, "分享笔记", "Share posts"),
        tool(DeviceToolID.Keychain, DeviceToolCategory.SystemPlatform, "加密存储", "Encrypted storage", "EncryptedSharedPreferences", "EncryptedSharedPreferences", "无需弹窗", "No prompt", false, "登录态", "Session"),
        tool(DeviceToolID.LocalStorage, DeviceToolCategory.SystemPlatform, "本地存储", "Local storage", "SharedPreferences / 文件缓存", "Prefs / file cache", "无需弹窗", "No prompt", false, "草稿、配置", "Drafts, config"),
        tool(DeviceToolID.BackgroundRefresh, DeviceToolCategory.SystemPlatform, "后台任务", "Background work", "WorkManager", "WorkManager", "系统调度", "System scheduled", false, "上传续传", "Upload resume"),
        tool(DeviceToolID.LiveActivity, DeviceToolCategory.SystemPlatform, "前台服务 / 通知进度", "Foreground service", "进度通知展示", "Progress notification UI", "FOREGROUND_SERVICE", "FOREGROUND_SERVICE", true, "配送进度", "Delivery"),
        tool(DeviceToolID.Pasteboard, DeviceToolCategory.SystemPlatform, "剪贴板", "Clipboard", "读写系统剪贴板", "Read / write clipboard", "较新系统有提示", "Paste prompts", false, "复制口令", "Copy codes"),
        tool(DeviceToolID.Contacts, DeviceToolCategory.SystemPlatform, "通讯录", "Contacts", "读联系人", "Read contacts", "READ_CONTACTS", "READ_CONTACTS", false, "邀请好友", "Invite friends"),
        tool(DeviceToolID.Calendar, DeviceToolCategory.SystemPlatform, "日历", "Calendar", "写入行程事件", "Write trip events", "WRITE_CALENDAR", "WRITE_CALENDAR", false, "行程入日历", "Trip → Calendar"),
        tool(DeviceToolID.Wallet, DeviceToolCategory.SystemPlatform, "钱包 / Pass", "Wallet / Pass", "Google Wallet 票证", "Google Wallet passes", "Wallet API", "Wallet API", true, "登机牌、门票", "Boarding pass"),
        tool(DeviceToolID.PhoneSms, DeviceToolCategory.SystemPlatform, "电话 / 短信", "Phone / SMS", "唤起 tel: / sms:", "Open tel: / sms:", "系统拨号面板", "System dialer", true, "客服电话", "CS call"),
        tool(DeviceToolID.Network, DeviceToolCategory.SystemPlatform, "网络 / 长连接", "Network / realtime", "HTTPS、WebSocket、局域网", "HTTPS, WebSocket, LAN", "INTERNET", "INTERNET", false, "IM、API", "IM, API"),
        tool(DeviceToolID.TrackingAtt, DeviceToolCategory.CommerceGrowth, "广告标识", "Ad ID / tracking", "GAID / 追踪同意", "GAID / consent", "AD_ID", "AD_ID", false, "广告归因", "Ad attribution"),
        tool(DeviceToolID.Payment, DeviceToolCategory.CommerceGrowth, "支付", "Payments", "Play Billing / 第三方支付", "Play Billing / 3rd-party", "Billing / SDK", "Billing / SDK", false, "会员、门票", "Membership"),
        tool(DeviceToolID.ThirdPartyLogin, DeviceToolCategory.CommerceGrowth, "第三方登录", "Third-party login", "Google / 微信等", "Google / WeChat etc.", "OAuth SDK", "OAuth SDK", false, "一键登录", "One-tap login"),
        tool(DeviceToolID.HealthKit, DeviceToolCategory.CommerceGrowth, "Health Connect", "Health Connect", "健康与活动数据", "Health & activity data", "Health Connect permissions", "Health Connect permissions", true, "运动打卡", "Fitness"),
    )

    fun tools(inCategory: DeviceToolCategory) = all.filter { it.category == inCategory }
    fun tool(forId: String) = all.firstOrNull { it.wireId == forId }

    private fun tool(
        id: DeviceToolID,
        category: DeviceToolCategory,
        titleZh: String,
        titleEn: String,
        subtitleZh: String,
        subtitleEn: String,
        permissionNoteZh: String,
        permissionNoteEn: String,
        requiresDevice: Boolean,
        examplesZh: String,
        examplesEn: String,
    ) = DeviceTool(id, category, titleZh, titleEn, subtitleZh, subtitleEn, permissionNoteZh, permissionNoteEn, requiresDevice, examplesZh, examplesEn)
}
