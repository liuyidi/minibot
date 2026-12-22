/** Device capability catalog — mirrors Android/iOS DeviceTool. */

export type DeviceToolCategoryId =
  | 'hardware'
  | 'media'
  | 'locationMap'
  | 'systemPlatform'
  | 'commerceGrowth';

export class DeviceToolItem {
  id: string;
  category: DeviceToolCategoryId;
  titleZh: string;
  titleEn: string;
  subtitleZh: string;
  subtitleEn: string;
  noteZh: string;
  noteEn: string;
  examplesZh: string;
  examplesEn: string;
  requiresDevice: boolean;
  tryable: boolean;

  constructor(
    id: string,
    category: DeviceToolCategoryId,
    titleZh: string,
    titleEn: string,
    subtitleZh: string,
    subtitleEn: string,
    noteZh: string,
    noteEn: string,
    examplesZh: string,
    examplesEn: string,
    requiresDevice: boolean = false,
    tryable: boolean = false,
  ) {
    this.id = id;
    this.category = category;
    this.titleZh = titleZh;
    this.titleEn = titleEn;
    this.subtitleZh = subtitleZh;
    this.subtitleEn = subtitleEn;
    this.noteZh = noteZh;
    this.noteEn = noteEn;
    this.examplesZh = examplesZh;
    this.examplesEn = examplesEn;
    this.requiresDevice = requiresDevice;
    this.tryable = tryable;
  }

  title(zh: boolean): string {
    return zh ? this.titleZh : this.titleEn;
  }

  subtitle(zh: boolean): string {
    return zh ? this.subtitleZh : this.subtitleEn;
  }

  note(zh: boolean): string {
    return zh ? this.noteZh : this.noteEn;
  }

  examples(zh: boolean): string {
    return zh ? this.examplesZh : this.examplesEn;
  }
}

export function categoryTitle(id: DeviceToolCategoryId, zh: boolean): string {
  if (id === 'hardware') {
    return zh ? '硬件外设' : 'Hardware';
  }
  if (id === 'media') {
    return zh ? '媒体创作' : 'Media';
  }
  if (id === 'locationMap') {
    return zh ? '位置与出行' : 'Location & travel';
  }
  if (id === 'commerceGrowth') {
    return zh ? '增长与交易' : 'Growth & commerce';
  }
  return zh ? '系统平台' : 'System platform';
}

export const DEVICE_CATEGORIES: DeviceToolCategoryId[] = [
  'hardware',
  'media',
  'locationMap',
  'systemPlatform',
  'commerceGrowth',
];

export const DEVICE_TOOLS: DeviceToolItem[] = [
  new DeviceToolItem('camera', 'hardware', '摄像头', 'Camera', '拍照、扫码、识图预览', 'Photo, scan, vision preview',
    '需相机权限', 'CAMERA permission', '小红书发笔记、扫码', 'Post notes, QR scan', true, false),
  new DeviceToolItem('flashlight', 'hardware', '手电筒', 'Flashlight', '后置 Torch 开关', 'Rear LED torch toggle',
    '真机', 'Device only', '夜间扫码补光', 'Lighting for scan', true, false),
  new DeviceToolItem('microphone', 'hardware', '麦克风', 'Microphone', '录音与语音输入', 'Recording & voice input',
    '需麦克风权限', 'RECORD_AUDIO', '拍视频、语音搜索', 'Video, voice search', true, false),
  new DeviceToolItem('bluetooth', 'hardware', '蓝牙', 'Bluetooth', 'BLE 扫描与连接', 'BLE scan & connect',
    'BLUETOOTH', 'BLUETOOTH', '耳机、外设', 'Audio, peripherals', true, false),
  new DeviceToolItem('nfc', 'hardware', 'NFC', 'NFC', '读标签 / 门禁卡类', 'Read tags / access cards',
    'NFC', 'NFC', '门禁、票证', 'Access, tickets', true, false),
  new DeviceToolItem('motion', 'hardware', '运动传感器', 'Motion', '加速度计 / 陀螺仪 / 计步', 'Accel / gyro / pedometer',
    '传感器权限', 'Sensor permission', '摇一摇、步数', 'Shake, steps', true, false),
  new DeviceToolItem('brightness', 'hardware', '屏幕亮度', 'Brightness', '读取 / 调节亮度', 'Read / set brightness',
    'WRITE_SETTINGS', 'WRITE_SETTINGS', '扫码页临时提亮', 'Brighten for QR', false, true),
  new DeviceToolItem('haptics', 'hardware', '触觉反馈', 'Haptics', '震动与触感', 'Vibration & haptics',
    'VIBRATE', 'VIBRATE', '下单成功反馈', 'Order feedback', false, true),
  new DeviceToolItem('biometrics', 'hardware', '生物识别', 'Biometrics', '指纹 / 面容', 'Fingerprint / face',
    'USE_BIOMETRIC', 'USE_BIOMETRIC', '支付确认', 'Pay confirm', true, false),
  new DeviceToolItem('arkit', 'hardware', 'AR / 深度', 'AR / Depth', 'AR 世界追踪', 'AR tracking',
    'CAMERA + AR', 'CAMERA + AR', '试妆/测量', 'Try-on / measure', true, false),

  new DeviceToolItem('photos', 'media', '相册', 'Photos', '选图 / 存图 / 视频', 'Pick / save photos & video',
    '相册权限', 'Photo library', '发笔记选图', 'Posts', false, true),
  new DeviceToolItem('videoCapture', 'media', '视频拍摄', 'Video capture', '录像与基础采集', 'Video recording',
    'CAMERA + MIC', 'CAMERA + MIC', '短视频', 'Short video', true, false),
  new DeviceToolItem('liveStream', 'media', '直播推流', 'Live streaming', '采集 + 推流', 'Capture + ingest',
    'CAMERA/MIC + SDK', 'CAMERA/MIC + SDK', '直播带货', 'Live commerce', true, false),

  new DeviceToolItem('location', 'locationMap', '定位', 'Location', '前台定位与航向', 'Foreground location',
    '定位权限', 'Location permission', '同城、附近门店', 'Nearby', false, true),
  new DeviceToolItem('maps', 'locationMap', '地图', 'Maps', '展示地图 / 唤起地图 App', 'Show map / open maps',
    '定位可选', 'Location optional', '酒店周边', 'Hotels', false, true),
  new DeviceToolItem('backgroundLocation', 'locationMap', '后台定位', 'Background location', '行程中持续定位',
    'Continuous location', '后台定位权限', 'Background location', '物流追踪', 'Logistics', true, false),

  new DeviceToolItem('push', 'systemPlatform', '推送通知', 'Push notifications', 'Push Kit / 本地通知',
    'Push Kit / local notifications', '通知权限', 'Notification permission', '互动提醒', 'Alerts', false, false),
  new DeviceToolItem('deepLink', 'systemPlatform', '深链 / App Link', 'Deep link / App Link', '打开 URL、回流落地页',
    'Open URLs & return paths', 'Want / URI', 'Want / URI', '分享回流', 'Share return', false, true),
  new DeviceToolItem('share', 'systemPlatform', '系统分享', 'Share sheet', '系统分享面板', 'System share sheet',
    '无需额外权限', 'No extra permission', '分享笔记', 'Share posts', false, true),
  new DeviceToolItem('keychain', 'systemPlatform', '加密存储', 'Encrypted storage', 'Preferences / HUKS',
    'Preferences / HUKS', '无需弹窗', 'No prompt', '登录态', 'Session', false, true),
  new DeviceToolItem('localStorage', 'systemPlatform', '本地存储', 'Local storage', 'Preferences / 文件缓存',
    'Prefs / file cache', '无需弹窗', 'No prompt', '草稿、配置', 'Drafts, config', false, true),
  new DeviceToolItem('backgroundRefresh', 'systemPlatform', '后台任务', 'Background work', '后台任务调度',
    'Background scheduling', '系统调度', 'System scheduled', '上传续传', 'Upload resume', false, false),
  new DeviceToolItem('liveActivity', 'systemPlatform', '前台服务 / 通知进度', 'Foreground service', '进度通知展示',
    'Progress notification UI', '前台服务', 'Foreground service', '配送进度', 'Delivery', true, false),
  new DeviceToolItem('pasteboard', 'systemPlatform', '剪贴板', 'Clipboard', '读写系统剪贴板',
    'Read / write clipboard', 'READ_PASTEBOARD', 'READ_PASTEBOARD', '复制口令', 'Copy codes', false, true),
  new DeviceToolItem('contacts', 'systemPlatform', '通讯录', 'Contacts', '读联系人', 'Read contacts',
    'READ_CONTACTS', 'READ_CONTACTS', '邀请好友', 'Invite friends', false, false),
  new DeviceToolItem('calendar', 'systemPlatform', '日历', 'Calendar', '写入行程事件', 'Write trip events',
    'WRITE_CALENDAR', 'WRITE_CALENDAR', '行程入日历', 'Trip → Calendar', false, false),
  new DeviceToolItem('wallet', 'systemPlatform', '钱包 / Pass', 'Wallet / Pass', '票证能力', 'Wallet passes',
    'Wallet API', 'Wallet API', '登机牌、门票', 'Boarding pass', true, false),
  new DeviceToolItem('phoneSms', 'systemPlatform', '电话 / 短信', 'Phone / SMS', '唤起 tel: / sms:',
    'Open tel: / sms:', '系统拨号面板', 'System dialer', '客服电话', 'CS call', true, true),
  new DeviceToolItem('network', 'systemPlatform', '网络 / 长连接', 'Network / realtime', 'HTTPS、WebSocket、局域网',
    'HTTPS, WebSocket, LAN', 'INTERNET', 'INTERNET', 'IM、API', 'IM, API', false, true),

  new DeviceToolItem('trackingATT', 'commerceGrowth', '广告标识', 'Ad ID / tracking', '广告标识 / 追踪同意',
    'Ad ID / consent', '广告权限', 'Ad permission', '广告归因', 'Ad attribution', false, false),
  new DeviceToolItem('payment', 'commerceGrowth', '支付', 'Payments', 'IAP / 第三方支付', 'IAP / 3rd-party',
    'Billing / SDK', 'Billing / SDK', '会员、门票', 'Membership', false, false),
  new DeviceToolItem('thirdPartyLogin', 'commerceGrowth', '第三方登录', 'Third-party login', 'Google / 微信等',
    'Google / WeChat etc.', 'OAuth SDK', 'OAuth SDK', '一键登录', 'One-tap login', false, false),
  new DeviceToolItem('healthKit', 'commerceGrowth', '健康数据', 'Health data', '健康与活动数据',
    'Health & activity data', '健康权限', 'Health permissions', '运动打卡', 'Fitness', true, false),
];

export function toolsInCategory(category: DeviceToolCategoryId): DeviceToolItem[] {
  return DEVICE_TOOLS.filter((t: DeviceToolItem) => t.category === category);
}

export function toolById(id: string): DeviceToolItem | undefined {
  return DEVICE_TOOLS.find((t: DeviceToolItem) => t.id === id);
}
