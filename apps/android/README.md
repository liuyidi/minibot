# minibot Android

Kotlin / Jetpack Compose 客户端：对接 minibot Gateway（`bootstrap` + REST sessions + WS multiplex）。

合同对齐 `docs/client-api.md` / `packages/minibot-client` / `apps/ios`。

## 结构

```text
apps/android/
  minibot-client/   # Kotlin 协议层（对应 apps/ios/MinibotClient）
  app/              # Compose App（对应 apps/ios/MinibotApp）
```

| iOS | Android |
|-----|---------|
| `MinibotClient/` | `minibot-client/` |
| `MinibotApp/Features/{Auth,Sessions,Chat,Settings,Devices}` | `app/.../features/{auth,sessions,chat,settings,devices}` |
| `Services/{AppModel,PreferencesStore,MiniAuthClient}` | `services/` |
| `Theme/` | `theme/` |

## 要求

- Android Studio Ladybug+ / JDK 17
- `minSdk 26`，Compose + Material3
- 可访问的 Gateway：默认 `https://bot.liuyidi.me`，或本机（模拟器 `http://10.0.2.2:8766`，真机局域网 IP `:8766`）

## 跑起来

```bash
# 协议层单测
cd apps/android && ./gradlew :minibot-client:test

# 安装 Debug APK（需本机 Android SDK；可写 local.properties 的 sdk.dir）
./gradlew :app:installDebug
```

在 Android Studio 打开 `apps/android` → 选模拟器或真机 → Run。

设置页可改 Base URL / Gateway secret / Access Token（EncryptedSharedPreferences）。真机连本机 Gateway 时用电脑局域网 IP，并确保 `network_security_config` 允许 cleartext。

### 鉴权说明

| 目标 | 怎么连 |
|------|--------|
| `https://bot.liuyidi.me`（默认） | 启动时走 mini-auth 登录页（邮箱 OTP / Demo）；也可用 Gateway secret |
| 本地 Gateway | 「服务器」把 Base URL 改成 `http://10.0.2.2:8766`（模拟器）或 `http://<电脑局域网IP>:8766`（真机）；本机 `MINIBOT_SERVER_REQUIRE_AUTH=false` 启动 |

本地启动示例：

```bash
cd minibot
MINIBOT_SERVER_REQUIRE_AUTH=false MINIBOT_SERVER_AUTH_PROVIDER=local \
  .venv/bin/minibot
```

### 模拟器 Demo 登录连不上 `auth.liuyidi.me` / `116.62.35.*`

本机开了 VPN/TUN（如 v2rayN）时，模拟器 QEMU NAT（`10.0.2.2`）常会坏掉，但 `adb reverse` 仍可用。绕过方式：

```bash
# 模拟器已启动且已 installDebug 后
bash apps/android/scripts/emu-auth-via-host.sh
```

脚本会在本机起 auth/gateway 反向代理，经 `adb reverse` 映射到模拟器 `127.0.0.1`，并改写 App 的 Auth/Gateway Base URL。模拟器重启后需重跑。

## MVP 范围

- Sessions 列表 / 新建 / 流式聊天、abort、reasoning、附件
- **设备** Tab：硬件 / 媒体 / 定位出行 / 系统平台 / 增长交易能力目录 + 详情试用（震动、分享、剪贴板、地图、深链等）
- 主题（system / light / dark）与「我的」设置面
- Gateway URL + optional secret / access token
- 应用内 mini-auth 登录（邮箱 OTP + Demo；Google/GitHub 占位）

未做：HITL 审批 UI、完整工具调用卡片、OAuth 第三方登录；部分设备能力需额外权限 / SDK。
