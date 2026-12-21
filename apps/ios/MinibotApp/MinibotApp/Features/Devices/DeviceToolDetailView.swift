import ActivityKit
import AppTrackingTransparency
import ARKit
import AuthenticationServices
import AVFoundation
import Contacts
import CoreBluetooth
import CoreLocation
import CoreMotion
import CoreNFC
import EventKit
import HealthKit
import LocalAuthentication
import MapKit
import PassKit
import Photos
import SwiftUI
import UIKit
import UserNotifications

struct DeviceToolDetailView: View {
    @EnvironmentObject private var app: AppModel
    @Environment(\.brand) private var brand
    @Environment(\.openURL) private var openURL
    let tool: DeviceTool

    @State private var statusText = ""
    @State private var torchOn = false
    @State private var brightness: Double = Double(UIScreen.main.brightness)
    @State private var showShare = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var capturedImage: UIImage?
    @State private var locationText = ""
    @State private var motionText = ""
    @State private var recording = false
    @StateObject private var locationProbe = LocationProbe()
    @StateObject private var bleProbe = BLEProbe()
    @State private var audioRecorder: AVAudioRecorder?
    @State private var motionManager: CMMotionManager?

    private var zh: Bool { app.preferences.isZh }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                SettingsGroup(title: zh ? "说明" : "About") {
                    infoBlock(tool.subtitle(zh: zh), secondary: false)
                    hairline
                    infoBlock(tool.permissionNote(zh: zh), secondary: true)
                    hairline
                    infoBlock((zh ? "产品例：" : "Examples: ") + tool.examples(zh: zh), secondary: true)
                }

                SettingsGroup(title: zh ? "试用" : "Try it") {
                    actionArea
                }

                if let capturedImage {
                    Image(uiImage: capturedImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                if !statusText.isEmpty {
                    Text(statusText)
                        .font(.system(size: 13))
                        .foregroundStyle(brand.muted)
                        .padding(.horizontal, 4)
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle(tool.title(zh: zh))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(image: $capturedImage)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showLibrary) {
            ImagePicker(image: $capturedImage)
        }
        .onAppear {
            if tool.id == .brightness { brightness = Double(UIScreen.main.brightness) }
            if tool.id == .push { refreshPushStatus() }
        }
        .onChange(of: capturedImage) { _, img in
            if img != nil {
                statusText = zh ? "已获取图片" : "Image captured"
            }
        }
    }

    private var shareItems: [Any] {
        var items: [Any] = ["Minibot · \(tool.titleZh)"]
        if let url = URL(string: "https://bot.liuyidi.me") {
            items.append(url)
        }
        return items
    }

    private var hairline: some View {
        Rectangle().fill(brand.border).frame(height: 0.5).padding(.leading, 16)
    }

    private func infoBlock(_ text: String, secondary: Bool) -> some View {
        Text(text)
            .font(.system(size: secondary ? 13 : 15))
            .foregroundStyle(secondary ? brand.textSecondary : brand.text)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: tool.systemImage)
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(brand.onPrimary)
                .frame(width: 64, height: 64)
                .background(brand.primary)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 6) {
                Text(tool.title(zh: zh))
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(brand.heading)
                Text(tool.category.title(zh: zh))
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
                if tool.requiresDevice {
                    Text(zh ? "建议在真机上试用" : "Best on a real device")
                        .font(.system(size: 12))
                        .foregroundStyle(brand.muted)
                }
            }
            Spacer()
        }
    }

    @ViewBuilder
    private var actionArea: some View {
        switch tool.id {
        case .camera:
            VStack(spacing: 0) {
                primaryButton(zh ? "打开相机拍照" : "Open camera") {
                    #if targetEnvironment(simulator)
                    statusText = zh ? "模拟器无相机，改用相册" : "No camera on simulator — use library"
                    showLibrary = true
                    #else
                    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
                        statusText = zh ? "相机不可用" : "Camera unavailable"
                        return
                    }
                    showCamera = true
                    #endif
                }
            }
        case .photos:
            VStack(spacing: 0) {
                primaryButton(zh ? "从相册选图" : "Pick from library") { showLibrary = true }
                hairline
                primaryButton(zh ? "保存演示图到相册" : "Save demo image") { saveDemoImage() }
            }
        case .videoCapture, .liveStream:
            noteThen(zh
                     ? "完整录像/推流需 AVCaptureSession + 推流 SDK；当前可验证相机与麦克风权限。"
                     : "Full capture/ingest needs AVCaptureSession + SDK; permission check available.") {
                requestAVPermissions()
            }
        case .flashlight:
            toggleRow(title: zh ? "打开手电筒" : "Torch on", isOn: $torchOn, onChange: setTorch)
        case .microphone:
            primaryButton(recording
                          ? (zh ? "停止录音" : "Stop recording")
                          : (zh ? "开始短录音" : "Start short recording")) {
                toggleRecording()
            }
        case .bluetooth:
            VStack(spacing: 0) {
                primaryButton(zh ? "扫描附近 BLE（5 秒）" : "Scan BLE (5s)") {
                    bleProbe.scan { text in
                        statusText = text
                    }
                }
                if !bleProbe.lastResult.isEmpty {
                    hairline
                    Text(bleProbe.lastResult)
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)
                        .padding(16)
                }
            }
        case .nfc:
            primaryButton(zh ? "开始 NFC 读取" : "Start NFC session") { startNFC() }
        case .motion:
            primaryButton(zh ? "读取加速度（1 秒）" : "Read accelerometer (1s)") { readMotion() }
        case .haptics:
            primaryButton(zh ? "触发触感" : "Fire haptic") {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                statusText = zh ? "已触发 success 触感" : "Fired success haptic"
            }
        case .brightness:
            VStack(alignment: .leading, spacing: 10) {
                Text(zh ? "屏幕亮度" : "Brightness")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(brand.text)
                Slider(value: $brightness, in: 0 ... 1) { editing in
                    if !editing {
                        UIScreen.main.brightness = CGFloat(brightness)
                        statusText = String(format: zh ? "亮度 %.0f%%" : "Brightness %.0f%%", brightness * 100)
                    }
                }
                .tint(brand.primary)
            }
            .padding(16)
        case .biometrics:
            primaryButton(zh ? "验证 Face ID / Touch ID" : "Authenticate", action: authenticate)
        case .arkit:
            noteThen(zh
                     ? "ARKit 需专用 SceneView；此处检查设备是否支持世界追踪。"
                     : "ARKit needs a SceneView; check world-tracking support here.") {
                #if targetEnvironment(simulator)
                statusText = zh ? "模拟器不支持 ARKit" : "ARKit unavailable on simulator"
                #else
                statusText = ARWorldTrackingConfiguration.isSupported
                    ? (zh ? "支持世界追踪" : "World tracking supported")
                    : (zh ? "不支持世界追踪" : "World tracking unsupported")
                #endif
            }
        case .push:
            VStack(spacing: 0) {
                primaryButton(zh ? "请求通知权限" : "Request permission") { requestPush() }
                hairline
                primaryButton(zh ? "发送本地测试通知" : "Send local test notification") { scheduleLocalPush() }
                hairline
                Text(zh
                     ? "远程 APNs 还需 Apple 证书/Key 与服务端 device token 上报。"
                     : "Remote APNs still needs Apple credentials + server token registration.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
                    .padding(16)
            }
        case .share:
            primaryButton(zh ? "打开系统分享" : "Open share sheet") { showShare = true }
        case .deepLink:
            VStack(spacing: 0) {
                primaryButton(zh ? "打开 https://bot.liuyidi.me" : "Open https://bot.liuyidi.me") {
                    if let url = URL(string: "https://bot.liuyidi.me") {
                        openURL(url)
                        statusText = zh ? "已唤起系统浏览器/App" : "Opened URL"
                    }
                }
                hairline
                primaryButton(zh ? "打开 minibot://tools" : "Open minibot://tools") {
                    if let url = URL(string: "minibot://tools") {
                        openURL(url)
                        statusText = zh ? "已打开自定义 scheme" : "Opened custom scheme"
                    }
                }
            }
        case .maps:
            VStack(spacing: 0) {
                primaryButton(zh ? "在 Apple 地图打开三里屯" : "Open Sanlitun in Maps") {
                    openMaps()
                }
                hairline
                Map(initialPosition: .region(MKCoordinateRegion(
                    center: CLLocationCoordinate2D(latitude: 39.933, longitude: 116.447),
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                )))
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(16)
            }
        case .location:
            VStack(spacing: 0) {
                primaryButton(zh ? "请求定位并读取一次" : "Request location once") {
                    locationProbe.requestOnce(always: false) { text in
                        locationText = text
                        statusText = text
                    }
                }
                if !locationText.isEmpty {
                    hairline
                    Text(locationText)
                        .font(.system(size: 13))
                        .foregroundStyle(brand.textSecondary)
                        .padding(16)
                }
            }
        case .backgroundLocation:
            primaryButton(zh ? "请求 Always 定位授权" : "Request Always authorization") {
                locationProbe.requestOnce(always: true) { text in
                    locationText = text
                    statusText = text
                }
            }
        case .calendar:
            primaryButton(zh ? "写入测试日程（1 小时后）" : "Add test event (+1h)") {
                addCalendarEvent()
            }
        case .contacts:
            primaryButton(zh ? "读取通讯录数量" : "Count contacts") { countContacts() }
        case .keychain:
            VStack(spacing: 0) {
                primaryButton(zh ? "写入 Keychain 测试项" : "Write Keychain test item") {
                    KeychainStore.set("demo-\(Int(Date().timeIntervalSince1970))", forKey: "minibot.deviceToolDemo")
                    statusText = zh ? "已写入 minibot.deviceToolDemo" : "Wrote minibot.deviceToolDemo"
                }
                hairline
                primaryButton(zh ? "读取 Keychain 测试项" : "Read Keychain test item") {
                    let v = KeychainStore.get("minibot.deviceToolDemo") ?? "(empty)"
                    statusText = zh ? "读取：\(v)" : "Read: \(v)"
                }
            }
        case .localStorage:
            VStack(spacing: 0) {
                primaryButton(zh ? "写入 UserDefaults" : "Write UserDefaults") {
                    UserDefaults.standard.set(Date().description, forKey: "minibot.deviceTool.cache")
                    statusText = zh ? "已写入" : "Written"
                }
                hairline
                primaryButton(zh ? "读取 UserDefaults" : "Read UserDefaults") {
                    statusText = UserDefaults.standard.string(forKey: "minibot.deviceTool.cache") ?? "(empty)"
                }
            }
        case .pasteboard:
            VStack(spacing: 0) {
                primaryButton(zh ? "复制「Minibot 口令」" : "Copy sample text") {
                    UIPasteboard.general.string = "Minibot-\(Int(Date().timeIntervalSince1970))"
                    statusText = zh ? "已复制到剪贴板" : "Copied"
                }
                hairline
                primaryButton(zh ? "读取剪贴板" : "Read pasteboard") {
                    statusText = UIPasteboard.general.string ?? "(empty)"
                }
            }
        case .phoneSms:
            VStack(spacing: 0) {
                primaryButton(zh ? "拨打客服示意（10086）" : "Dial sample (10086)") {
                    if let url = URL(string: "tel://10086") { openURL(url) }
                }
                hairline
                primaryButton(zh ? "打开短信示意" : "Open SMS composer") {
                    if let url = URL(string: "sms:10086&body=Minibot") { openURL(url) }
                }
            }
        case .backgroundRefresh:
            primaryButton(zh ? "查看后台刷新状态" : "Check background refresh status") {
                let status = UIApplication.shared.backgroundRefreshStatus
                switch status {
                case .available: statusText = zh ? "后台刷新：可用" : "Background refresh: available"
                case .denied: statusText = zh ? "后台刷新：用户关闭" : "Background refresh: denied"
                case .restricted: statusText = zh ? "后台刷新：受限" : "Background refresh: restricted"
                @unknown default: statusText = "unknown"
                }
            }
        case .liveActivity:
            primaryButton(zh ? "检查 Live Activity 授权" : "Check Live Activity auth") {
                if #available(iOS 16.2, *) {
                    let enabled = ActivityAuthorizationInfo().areActivitiesEnabled
                    statusText = enabled
                        ? (zh ? "Live Activities 已开启（完整灵动岛需 Widget Extension）" : "Live Activities enabled (widget ext. for Island)")
                        : (zh ? "Live Activities 未开启" : "Live Activities disabled")
                } else {
                    statusText = "Requires iOS 16.2+"
                }
            }
        case .wallet:
            primaryButton(zh ? "检查 PassKit 是否可用" : "Check PassKit availability") {
                statusText = PKAddPassesViewController.canAddPasses()
                    ? (zh ? "可以添加 Pass" : "Can add passes")
                    : (zh ? "当前无法添加 Pass" : "Cannot add passes")
            }
        case .trackingATT:
            primaryButton(zh ? "请求 ATT 追踪授权" : "Request tracking authorization") {
                requestATT()
            }
        case .payment:
            primaryButton(zh ? "检查 Apple Pay 是否可用" : "Check Apple Pay") {
                statusText = PKPaymentAuthorizationController.canMakePayments()
                    ? (zh ? "设备支持 Apple Pay（第三方支付需各自 SDK）" : "Apple Pay available (3rd-party needs SDKs)")
                    : (zh ? "Apple Pay 不可用" : "Apple Pay unavailable")
            }
        case .thirdPartyLogin:
            VStack(alignment: .leading, spacing: 12) {
                Text(zh
                     ? "Sign in with Apple 按钮如下；微信等需各自 SDK。"
                     : "Sign in with Apple below; WeChat etc. need SDKs.")
                    .font(.system(size: 13))
                    .foregroundStyle(brand.textSecondary)
                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    switch result {
                    case .success:
                        statusText = zh ? "Apple 登录回调成功（本地演示）" : "Apple sign-in success (demo)"
                    case .failure(let error):
                        statusText = error.localizedDescription
                    }
                }
                .signInWithAppleButtonStyle(.black)
                .frame(height: 44)
            }
            .padding(16)
        case .healthKit:
            primaryButton(zh ? "检查 HealthKit 可用性" : "Check HealthKit") {
                statusText = HKHealthStore.isHealthDataAvailable()
                    ? (zh ? "HealthKit 可用（完整读写需 entitlement）" : "HealthKit available (entitlement for R/W)")
                    : (zh ? "HealthKit 不可用" : "HealthKit unavailable")
            }
        case .network:
            primaryButton(zh ? "探测 Gateway /health" : "Probe Gateway /health") {
                Task { await probeHealth() }
            }
        }
    }

    private func noteThen(_ note: String, actionTitle: String? = nil, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(note)
                .font(.system(size: 14))
                .foregroundStyle(brand.textSecondary)
            primaryButton(actionTitle ?? (zh ? "检查权限 / 能力" : "Check permission / capability"), action: action)
        }
        .padding(16)
    }

    private func toggleRow(title: String, isOn: Binding<Bool>, onChange: @escaping (Bool) -> Void) -> some View {
        Toggle(isOn: Binding(
            get: { isOn.wrappedValue },
            set: { newValue in
                isOn.wrappedValue = newValue
                onChange(newValue)
            }
        )) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(brand.text)
        }
        .tint(brand.primary)
        .padding(16)
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(brand.onPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(brand.primary)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(16)
    }

    // MARK: - Actions

    private func setTorch(_ on: Bool) {
        #if targetEnvironment(simulator)
        statusText = zh ? "模拟器不支持手电筒" : "Torch unavailable on simulator"
        torchOn = false
        #else
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else {
            statusText = zh ? "当前设备无手电筒" : "No torch"
            torchOn = false
            return
        }
        do {
            try device.lockForConfiguration()
            if on { try device.setTorchModeOn(level: 1.0) } else { device.torchMode = .off }
            device.unlockForConfiguration()
            statusText = on ? (zh ? "手电筒已打开" : "Torch on") : (zh ? "手电筒已关闭" : "Torch off")
        } catch {
            statusText = error.localizedDescription
            torchOn = false
        }
        #endif
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            statusText = error?.localizedDescription ?? (zh ? "生物识别不可用" : "Unavailable")
            return
        }
        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: zh ? "验证以使用设备工具" : "Authenticate for device tools"
        ) { ok, err in
            DispatchQueue.main.async {
                statusText = ok
                    ? (zh ? "验证成功" : "Authenticated")
                    : (err?.localizedDescription ?? (zh ? "验证失败" : "Failed"))
            }
        }
    }

    private func refreshPushStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                statusText = zh
                    ? "通知权限 raw=\(settings.authorizationStatus.rawValue)（2=denied 3=authorized）"
                    : "Notification auth raw=\(settings.authorizationStatus.rawValue)"
            }
        }
    }

    private func requestPush() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                if let error {
                    statusText = error.localizedDescription
                } else {
                    statusText = granted
                        ? (zh ? "已授权通知；可发本地测试。远程推送还需注册 APNs。" : "Authorized; local test OK. Remote still needs APNs.")
                        : (zh ? "用户未授权通知" : "Not authorized")
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    private func scheduleLocalPush() {
        let content = UNMutableNotificationContent()
        content.title = "Minibot"
        content.body = zh ? "这是一条本地测试推送" : "Local test notification"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req) { error in
            DispatchQueue.main.async {
                statusText = error?.localizedDescription ?? (zh ? "已安排 2 秒后本地通知" : "Local notification in 2s")
            }
        }
    }

    private func openMaps() {
        let coord = CLLocationCoordinate2D(latitude: 39.933, longitude: 116.447)
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coord))
        item.name = zh ? "三里屯" : "Sanlitun"
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
        statusText = zh ? "已打开 Apple 地图" : "Opened Apple Maps"
    }

    private func addCalendarEvent() {
        let store = EKEventStore()
        let handler: (Bool, Error?) -> Void = { ok, error in
            DispatchQueue.main.async {
                guard ok else {
                    statusText = error?.localizedDescription ?? (zh ? "日历权限被拒绝" : "Calendar denied")
                    return
                }
                let event = EKEvent(eventStore: store)
                event.title = "Minibot test trip"
                event.startDate = Date().addingTimeInterval(3600)
                event.endDate = Date().addingTimeInterval(7200)
                event.calendar = store.defaultCalendarForNewEvents
                do {
                    try store.save(event, span: .thisEvent)
                    statusText = zh ? "已写入测试日程" : "Saved test event"
                } catch {
                    statusText = error.localizedDescription
                }
            }
        }
        if #available(iOS 17.0, *) {
            store.requestFullAccessToEvents(completion: handler)
        } else {
            store.requestAccess(to: .event, completion: handler)
        }
    }

    private func countContacts() {
        let store = CNContactStore()
        store.requestAccess(for: .contacts) { ok, error in
            DispatchQueue.main.async {
                guard ok else {
                    statusText = error?.localizedDescription ?? (zh ? "通讯录权限被拒绝" : "Contacts denied")
                    return
                }
                let keys = [CNContactGivenNameKey, CNContactFamilyNameKey] as [CNKeyDescriptor]
                let request = CNContactFetchRequest(keysToFetch: keys)
                var count = 0
                do {
                    try store.enumerateContacts(with: request) { _, _ in count += 1 }
                    statusText = zh ? "通讯录联系人：\(count)" : "Contacts: \(count)"
                } catch {
                    statusText = error.localizedDescription
                }
            }
        }
    }

    private func requestATT() {
        ATTrackingManager.requestTrackingAuthorization { status in
            DispatchQueue.main.async {
                statusText = zh ? "ATT 状态：\(status.rawValue)" : "ATT status: \(status.rawValue)"
            }
        }
    }

    private func requestAVPermissions() {
        AVCaptureDevice.requestAccess(for: .video) { cam in
            AVCaptureDevice.requestAccess(for: .audio) { mic in
                DispatchQueue.main.async {
                    statusText = zh
                        ? "相机=\(cam ? "是" : "否") 麦克风=\(mic ? "是" : "否")"
                        : "camera=\(cam) mic=\(mic)"
                }
            }
        }
    }

    private func saveDemoImage() {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200))
        let image = renderer.image { ctx in
            UIColor.systemOrange.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    statusText = zh ? "相册写入未授权" : "Photo add not authorized"
                }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }) { ok, error in
                DispatchQueue.main.async {
                    statusText = ok
                        ? (zh ? "已保存演示图" : "Saved demo image")
                        : (error?.localizedDescription ?? "failed")
                }
            }
        }
    }

    private func toggleRecording() {
        if recording {
            audioRecorder?.stop()
            recording = false
            statusText = zh ? "录音已停止" : "Recording stopped"
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                guard granted else {
                    statusText = zh ? "麦克风未授权" : "Mic denied"
                    return
                }
                do {
                    try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .default)
                    try AVAudioSession.sharedInstance().setActive(true)
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("minibot-demo.m4a")
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
                    ]
                    audioRecorder = try AVAudioRecorder(url: url, settings: settings)
                    audioRecorder?.record()
                    recording = true
                    statusText = zh ? "录音中…" : "Recording…"
                } catch {
                    statusText = error.localizedDescription
                }
            }
        }
    }

    private func readMotion() {
        let manager = CMMotionManager()
        guard manager.isAccelerometerAvailable else {
            statusText = zh ? "加速度计不可用" : "Accelerometer unavailable"
            return
        }
        motionManager = manager
        motionText = ""
        manager.accelerometerUpdateInterval = 0.1
        manager.startAccelerometerUpdates(to: .main) { data, error in
            if let error {
                statusText = error.localizedDescription
                manager.stopAccelerometerUpdates()
                return
            }
            if let data {
                motionText = String(format: "x=%.2f y=%.2f z=%.2f", data.acceleration.x, data.acceleration.y, data.acceleration.z)
                statusText = motionText
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            manager.stopAccelerometerUpdates()
            if motionText.isEmpty {
                statusText = zh ? "未读到数据" : "No data"
            }
        }
    }

    private func startNFC() {
        #if targetEnvironment(simulator)
        statusText = zh ? "模拟器不支持 NFC" : "NFC unavailable on simulator"
        #else
        guard NFCNDEFReaderSession.readingAvailable else {
            statusText = zh ? "设备不支持 NFC 读取" : "NFC reading unavailable"
            return
        }
        statusText = zh
            ? "NFC 读取需 NFCReaderSession + Capability；请在真机工程开启 Near Field Communication Tag Reading。"
            : "NFC needs NFCReaderSession + Capability on device."
        #endif
    }

    private func probeHealth() async {
        let base = app.preferences.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: "\(base)/health") else {
            statusText = "bad url"
            return
        }
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
            let body = String(data: data, encoding: .utf8) ?? ""
            statusText = "HTTP \(code): \(body)"
        } catch {
            statusText = error.localizedDescription
        }
    }
}

// MARK: - Helpers

@MainActor
final class LocationProbe: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var callback: ((String) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestOnce(always: Bool, _ completion: @escaping (String) -> Void) {
        callback = completion
        if always {
            manager.requestAlwaysAuthorization()
        } else {
            manager.requestWhenInUseAuthorization()
        }
        manager.requestLocation()
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let loc = locations.last
        Task { @MainActor in
            if let loc {
                callback?(String(format: "lat %.5f, lon %.5f ±%.0fm", loc.coordinate.latitude, loc.coordinate.longitude, loc.horizontalAccuracy))
            } else {
                callback?("no location")
            }
            callback = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            callback?(error.localizedDescription)
            callback = nil
        }
    }
}

@MainActor
final class BLEProbe: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var lastResult = ""
    private var manager: CBCentralManager?
    private var callback: ((String) -> Void)?
    private var found: [String] = []

    func scan(completion: @escaping (String) -> Void) {
        callback = completion
        found = []
        lastResult = "scanning…"
        manager = CBCentralManager(delegate: self, queue: .main)
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        Task { @MainActor in
            guard central.state == .poweredOn else {
                let msg = "BLE state=\(central.state.rawValue)"
                lastResult = msg
                callback?(msg)
                callback = nil
                return
            }
            central.scanForPeripherals(withServices: nil, options: nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                central.stopScan()
                guard let self else { return }
                let msg = self.found.isEmpty
                    ? "no peripherals (5s)"
                    : "found \(self.found.count): " + self.found.prefix(5).joined(separator: ", ")
                self.lastResult = msg
                self.callback?(msg)
                self.callback = nil
            }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name = peripheral.name ?? peripheral.identifier.uuidString
        Task { @MainActor in
            if !found.contains(name) {
                found.append(name)
            }
        }
    }
}
