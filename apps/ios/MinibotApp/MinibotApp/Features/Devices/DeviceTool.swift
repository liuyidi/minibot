import Foundation

enum DeviceToolCategory: String, CaseIterable, Identifiable {
    case hardware
    case media
    case locationMap
    case systemPlatform
    case commerceGrowth

    var id: String { rawValue }

    func title(zh: Bool) -> String {
        switch self {
        case .hardware: return zh ? "硬件外设" : "Hardware"
        case .media: return zh ? "媒体创作" : "Media"
        case .locationMap: return zh ? "位置与出行" : "Location & travel"
        case .systemPlatform: return zh ? "系统平台" : "System platform"
        case .commerceGrowth: return zh ? "增长与交易" : "Growth & commerce"
        }
    }
}

enum DeviceToolID: String, CaseIterable, Identifiable, Hashable {
    // hardware
    case camera
    case flashlight
    case microphone
    case bluetooth
    case nfc
    case motion
    case brightness
    case haptics
    case biometrics
    case arkit
    // media
    case photos
    case videoCapture
    case liveStream
    // location
    case location
    case maps
    case backgroundLocation
    // system platform
    case push
    case deepLink
    case share
    case keychain
    case localStorage
    case backgroundRefresh
    case liveActivity
    case pasteboard
    case contacts
    case calendar
    case wallet
    case phoneSms
    case network
    // commerce / growth
    case trackingATT
    case payment
    case thirdPartyLogin
    case healthKit

    var id: String { rawValue }
}

struct DeviceTool: Identifiable, Hashable {
    let id: DeviceToolID
    let category: DeviceToolCategory
    let titleZh: String
    let titleEn: String
    let subtitleZh: String
    let subtitleEn: String
    let systemImage: String
    let permissionNoteZh: String
    let permissionNoteEn: String
    let requiresDevice: Bool
    /// Typical product examples.
    let examplesZh: String
    let examplesEn: String

    func title(zh: Bool) -> String { zh ? titleZh : titleEn }
    func subtitle(zh: Bool) -> String { zh ? subtitleZh : subtitleEn }
    func permissionNote(zh: Bool) -> String { zh ? permissionNoteZh : permissionNoteEn }
    func examples(zh: Bool) -> String { zh ? examplesZh : examplesEn }
}

enum DeviceToolCatalog {
    static let all: [DeviceTool] = [
        // MARK: Hardware
        .init(id: .camera, category: .hardware,
              titleZh: "摄像头", titleEn: "Camera",
              subtitleZh: "拍照、扫码、识图预览",
              subtitleEn: "Photo, scan, vision preview",
              systemImage: "camera",
              permissionNoteZh: "NSCameraUsageDescription",
              permissionNoteEn: "NSCameraUsageDescription",
              requiresDevice: true,
              examplesZh: "小红书发笔记、扫码", examplesEn: "Post notes, QR scan"),
        .init(id: .flashlight, category: .hardware,
              titleZh: "手电筒", titleEn: "Flashlight",
              subtitleZh: "后置 Torch 开关",
              subtitleEn: "Rear LED torch toggle",
              systemImage: "flashlight.on.fill",
              permissionNoteZh: "无需隐私弹窗；真机",
              permissionNoteEn: "No prompt; device only",
              requiresDevice: true,
              examplesZh: "夜间扫码补光", examplesEn: "Lighting for scan"),
        .init(id: .microphone, category: .hardware,
              titleZh: "麦克风", titleEn: "Microphone",
              subtitleZh: "录音与语音输入",
              subtitleEn: "Recording & voice input",
              systemImage: "mic",
              permissionNoteZh: "NSMicrophoneUsageDescription",
              permissionNoteEn: "NSMicrophoneUsageDescription",
              requiresDevice: true,
              examplesZh: "拍视频、语音搜索、客服", examplesEn: "Video, voice search, CS"),
        .init(id: .bluetooth, category: .hardware,
              titleZh: "蓝牙", titleEn: "Bluetooth",
              subtitleZh: "BLE 扫描与连接",
              subtitleEn: "BLE scan & connect",
              systemImage: "wave.3.right",
              permissionNoteZh: "NSBluetoothAlwaysUsageDescription",
              permissionNoteEn: "NSBluetoothAlwaysUsageDescription",
              requiresDevice: true,
              examplesZh: "耳机、车钥匙、外设", examplesEn: "Audio, car key, peripherals"),
        .init(id: .nfc, category: .hardware,
              titleZh: "NFC", titleEn: "NFC",
              subtitleZh: "读标签 / 门禁卡类",
              subtitleEn: "Read tags / access cards",
              systemImage: "wave.3.left.circle",
              permissionNoteZh: "NFCReaderUsageDescription + Capability",
              permissionNoteEn: "NFCReaderUsageDescription + Capability",
              requiresDevice: true,
              examplesZh: "门禁、票证（部分场景）", examplesEn: "Access, tickets"),
        .init(id: .motion, category: .hardware,
              titleZh: "运动传感器", titleEn: "Motion",
              subtitleZh: "加速度计 / 陀螺仪 / 计步",
              subtitleEn: "Accel / gyro / pedometer",
              systemImage: "gyroscope",
              permissionNoteZh: "Core Motion；HealthKit 另授",
              permissionNoteEn: "Core Motion; HealthKit separate",
              requiresDevice: true,
              examplesZh: "摇一摇、步数、姿态", examplesEn: "Shake, steps, attitude"),
        .init(id: .brightness, category: .hardware,
              titleZh: "屏幕亮度", titleEn: "Brightness",
              subtitleZh: "读取 / 调节亮度",
              subtitleEn: "Read / set brightness",
              systemImage: "sun.max",
              permissionNoteZh: "系统 API，可能被系统覆盖",
              permissionNoteEn: "System API; may be overridden",
              requiresDevice: false,
              examplesZh: "扫码页临时提亮", examplesEn: "Brighten for QR"),
        .init(id: .haptics, category: .hardware,
              titleZh: "触觉反馈", titleEn: "Haptics",
              subtitleZh: "震动与触感",
              subtitleEn: "Vibration & haptics",
              systemImage: "waveform",
              permissionNoteZh: "无需权限",
              permissionNoteEn: "No permission",
              requiresDevice: false,
              examplesZh: "下单成功、点赞反馈", examplesEn: "Order / like feedback"),
        .init(id: .biometrics, category: .hardware,
              titleZh: "生物识别", titleEn: "Biometrics",
              subtitleZh: "Face ID / Touch ID",
              subtitleEn: "Face ID / Touch ID",
              systemImage: "faceid",
              permissionNoteZh: "NSFaceIDUsageDescription",
              permissionNoteEn: "NSFaceIDUsageDescription",
              requiresDevice: true,
              examplesZh: "支付确认、敏感操作", examplesEn: "Pay / sensitive actions"),
        .init(id: .arkit, category: .hardware,
              titleZh: "AR / 原深感", titleEn: "AR / Depth",
              subtitleZh: "ARKit 世界追踪与深度",
              subtitleEn: "ARKit tracking & depth",
              systemImage: "arkit",
              permissionNoteZh: "相机 + 机型支持",
              permissionNoteEn: "Camera + device support",
              requiresDevice: true,
              examplesZh: "试妆/空间测量类", examplesEn: "Try-on / measure"),

        // MARK: Media
        .init(id: .photos, category: .media,
              titleZh: "相册", titleEn: "Photos",
              subtitleZh: "选图 / 存图 / 视频",
              subtitleEn: "Pick / save photos & video",
              systemImage: "photo.on.rectangle",
              permissionNoteZh: "NSPhotoLibraryUsageDescription",
              permissionNoteEn: "NSPhotoLibraryUsageDescription",
              requiresDevice: false,
              examplesZh: "发笔记选图、证件上传", examplesEn: "Posts, ID upload"),
        .init(id: .videoCapture, category: .media,
              titleZh: "视频拍摄", titleEn: "Video capture",
              subtitleZh: "录像与基础采集管线",
              subtitleEn: "Video recording pipeline",
              systemImage: "video",
              permissionNoteZh: "相机 + 麦克风权限",
              permissionNoteEn: "Camera + mic",
              requiresDevice: true,
              examplesZh: "小红书短视频", examplesEn: "Short video"),
        .init(id: .liveStream, category: .media,
              titleZh: "直播推流", titleEn: "Live streaming",
              subtitleZh: "采集 + 推流（常接第三方 SDK）",
              subtitleEn: "Capture + ingest (often 3rd-party SDK)",
              systemImage: "dot.radiowaves.left.and.right",
              permissionNoteZh: "相机/麦 + 网络；推流 SDK",
              permissionNoteEn: "Camera/mic + network + SDK",
              requiresDevice: true,
              examplesZh: "直播带货", examplesEn: "Live commerce"),

        // MARK: Location
        .init(id: .location, category: .locationMap,
              titleZh: "定位", titleEn: "Location",
              subtitleZh: "前台定位与航向",
              subtitleEn: "Foreground location & heading",
              systemImage: "location",
              permissionNoteZh: "NSLocationWhenInUseUsageDescription",
              permissionNoteEn: "NSLocationWhenInUseUsageDescription",
              requiresDevice: false,
              examplesZh: "同城、附近门店", examplesEn: "Nearby, city feed"),
        .init(id: .maps, category: .locationMap,
              titleZh: "地图", titleEn: "Maps",
              subtitleZh: "展示地图 / 唤起 Apple 地图",
              subtitleEn: "Show map / open Apple Maps",
              systemImage: "map",
              permissionNoteZh: "定位可选；MapKit",
              permissionNoteEn: "Location optional; MapKit",
              requiresDevice: false,
              examplesZh: "酒店周边、打车导航", examplesEn: "Hotels, ride-hail"),
        .init(id: .backgroundLocation, category: .locationMap,
              titleZh: "后台定位", titleEn: "Background location",
              subtitleZh: "行程中持续定位（审核严）",
              subtitleEn: "Continuous location (strict review)",
              systemImage: "location.north.line",
              permissionNoteZh: "NSLocationAlwaysAndWhenInUseUsageDescription + Background Modes",
              permissionNoteEn: "Always auth + Background Modes",
              requiresDevice: true,
              examplesZh: "用车行程、物流追踪", examplesEn: "Ride / logistics tracking"),

        // MARK: System platform
        .init(id: .push, category: .systemPlatform,
              titleZh: "推送通知", titleEn: "Push notifications",
              subtitleZh: "APNs 权限、本地测试通知",
              subtitleEn: "APNs permission & local test",
              systemImage: "bell.badge",
              permissionNoteZh: "UserNotifications；远程推送还需证书/Token",
              permissionNoteEn: "UserNotifications; remote needs certs/token",
              requiresDevice: false,
              examplesZh: "互动提醒、航班变动", examplesEn: "Social alerts, flight changes"),
        .init(id: .deepLink, category: .systemPlatform,
              titleZh: "深链 / Universal Link", titleEn: "Deep link / Universal Link",
              subtitleZh: "打开 URL、回流落地页",
              subtitleEn: "Open URLs & return paths",
              systemImage: "link",
              permissionNoteZh: "Associated Domains（Universal Link）",
              permissionNoteEn: "Associated Domains",
              requiresDevice: false,
              examplesZh: "分享回流、广告落地", examplesEn: "Share return, ads"),
        .init(id: .share, category: .systemPlatform,
              titleZh: "系统分享", titleEn: "Share sheet",
              subtitleZh: "UIActivityViewController",
              subtitleEn: "UIActivityViewController",
              systemImage: "square.and.arrow.up",
              permissionNoteZh: "无需额外权限",
              permissionNoteEn: "No extra permission",
              requiresDevice: false,
              examplesZh: "分享笔记/订单", examplesEn: "Share posts/orders"),
        .init(id: .keychain, category: .systemPlatform,
              titleZh: "Keychain", titleEn: "Keychain",
              subtitleZh: "安全存储 Token / 密钥",
              subtitleEn: "Secure tokens / secrets",
              systemImage: "key.fill",
              permissionNoteZh: "无需弹窗",
              permissionNoteEn: "No prompt",
              requiresDevice: false,
              examplesZh: "登录态、支付凭证", examplesEn: "Session, credentials"),
        .init(id: .localStorage, category: .systemPlatform,
              titleZh: "本地存储", titleEn: "Local storage",
              subtitleZh: "UserDefaults / 文件缓存",
              subtitleEn: "UserDefaults / file cache",
              systemImage: "internaldrive",
              permissionNoteZh: "无需弹窗",
              permissionNoteEn: "No prompt",
              requiresDevice: false,
              examplesZh: "草稿、配置、离线缓存", examplesEn: "Drafts, config, cache"),
        .init(id: .backgroundRefresh, category: .systemPlatform,
              titleZh: "后台刷新", titleEn: "Background refresh",
              subtitleZh: "BGAppRefresh / 处理后台任务",
              subtitleEn: "BGAppRefresh / background tasks",
              systemImage: "arrow.clockwise.circle",
              permissionNoteZh: "Background Modes；系统调度",
              permissionNoteEn: "Background Modes; system scheduled",
              requiresDevice: false,
              examplesZh: "弱刷新、上传续传", examplesEn: "Refresh, upload resume"),
        .init(id: .liveActivity, category: .systemPlatform,
              titleZh: "实时活动 / 灵动岛", titleEn: "Live Activity / Island",
              subtitleZh: "ActivityKit 进度展示",
              subtitleEn: "ActivityKit progress UI",
              systemImage: "platter.filled.bottom.and.arrow.down.iphone",
              permissionNoteZh: "需 ActivityKit / Widget Extension",
              permissionNoteEn: "Needs ActivityKit / widgets",
              requiresDevice: true,
              examplesZh: "航班、配送进度", examplesEn: "Flight / delivery"),
        .init(id: .pasteboard, category: .systemPlatform,
              titleZh: "剪贴板", titleEn: "Pasteboard",
              subtitleZh: "读写系统剪贴板",
              subtitleEn: "Read / write clipboard",
              systemImage: "doc.on.clipboard",
              permissionNoteZh: "读剪贴板有隐私提示（较新系统）",
              permissionNoteEn: "Paste prompts on newer iOS",
              requiresDevice: false,
              examplesZh: "复制口令、订单号", examplesEn: "Copy codes / order IDs"),
        .init(id: .contacts, category: .systemPlatform,
              titleZh: "通讯录", titleEn: "Contacts",
              subtitleZh: "读联系人（审核敏感）",
              subtitleEn: "Read contacts (sensitive)",
              systemImage: "person.crop.rectangle.stack",
              permissionNoteZh: "NSContactsUsageDescription",
              permissionNoteEn: "NSContactsUsageDescription",
              requiresDevice: false,
              examplesZh: "邀请好友（需合规）", examplesEn: "Invite friends"),
        .init(id: .calendar, category: .systemPlatform,
              titleZh: "日历", titleEn: "Calendar",
              subtitleZh: "写入行程事件",
              subtitleEn: "Write trip events",
              systemImage: "calendar",
              permissionNoteZh: "NSCalendarsFullAccessUsageDescription / 写入权限",
              permissionNoteEn: "Calendar full/write access",
              requiresDevice: false,
              examplesZh: "携程行程入日历", examplesEn: "Trip → Calendar"),
        .init(id: .wallet, category: .systemPlatform,
              titleZh: "钱包 / Pass", titleEn: "Wallet / PassKit",
              subtitleZh: "登机牌、票证 Pass",
              subtitleEn: "Boarding passes & tickets",
              systemImage: "wallet.pass",
              permissionNoteZh: "PassKit；需签发 Pass",
              permissionNoteEn: "PassKit; signed passes",
              requiresDevice: true,
              examplesZh: "登机牌、门票", examplesEn: "Boarding pass, tickets"),
        .init(id: .phoneSms, category: .systemPlatform,
              titleZh: "电话 / 短信", titleEn: "Phone / SMS",
              subtitleZh: "唤起 tel: / sms:",
              subtitleEn: "Open tel: / sms:",
              systemImage: "phone",
              permissionNoteZh: "系统拨号/短信面板",
              permissionNoteEn: "System dialer / Messages",
              requiresDevice: true,
              examplesZh: "客服电话、验证码短信", examplesEn: "CS call, OTP SMS"),
        .init(id: .network, category: .systemPlatform,
              titleZh: "网络 / 长连接", titleEn: "Network / realtime",
              subtitleZh: "HTTPS、WebSocket、本地网络",
              subtitleEn: "HTTPS, WebSocket, local network",
              systemImage: "network",
              permissionNoteZh: "本地网络可能需 Bonjour 说明",
              permissionNoteEn: "Local network may need Bonjour usage",
              requiresDevice: false,
              examplesZh: "IM、价态推送、API", examplesEn: "IM, pricing, API"),

        // MARK: Growth / commerce
        .init(id: .trackingATT, category: .commerceGrowth,
              titleZh: "广告追踪 ATT", titleEn: "App Tracking (ATT)",
              subtitleZh: "IDFA / 追踪授权",
              subtitleEn: "IDFA / tracking consent",
              systemImage: "hand.raised",
              permissionNoteZh: "NSUserTrackingUsageDescription",
              permissionNoteEn: "NSUserTrackingUsageDescription",
              requiresDevice: false,
              examplesZh: "广告归因（小红书等）", examplesEn: "Ad attribution"),
        .init(id: .payment, category: .commerceGrowth,
              titleZh: "支付", titleEn: "Payments",
              subtitleZh: "IAP / 第三方支付 SDK",
              subtitleEn: "IAP / 3rd-party pay SDKs",
              systemImage: "creditcard",
              permissionNoteZh: "StoreKit 或微信/支付宝 SDK",
              permissionNoteEn: "StoreKit or WeChat/Alipay SDK",
              requiresDevice: false,
              examplesZh: "会员、门票、酒店", examplesEn: "Membership, tickets, hotels"),
        .init(id: .thirdPartyLogin, category: .commerceGrowth,
              titleZh: "第三方登录", titleEn: "Third-party login",
              subtitleZh: "Sign in with Apple / 微信等",
              subtitleEn: "Sign in with Apple / WeChat etc.",
              systemImage: "person.badge.key",
              permissionNoteZh: "Sign in with Apple 审核常强制",
              permissionNoteEn: "Sign in with Apple often required",
              requiresDevice: false,
              examplesZh: "一键登录", examplesEn: "One-tap login"),
        .init(id: .healthKit, category: .commerceGrowth,
              titleZh: "HealthKit", titleEn: "HealthKit",
              subtitleZh: "健康与活动数据",
              subtitleEn: "Health & activity data",
              systemImage: "heart.text.square",
              permissionNoteZh: "NSHealthShare/UpdateUsageDescription",
              permissionNoteEn: "NSHealthShare/UpdateUsageDescription",
              requiresDevice: true,
              examplesZh: "运动打卡、保险类", examplesEn: "Fitness, insurance"),
    ]

    static func tools(in category: DeviceToolCategory) -> [DeviceTool] {
        all.filter { $0.category == category }
    }

    static func tool(for id: DeviceToolID) -> DeviceTool? {
        all.first { $0.id == id }
    }
}
