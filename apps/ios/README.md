# minibot iOS

Swift 原生客户端：对接 minibot Gateway（`bootstrap` + REST sessions + WS multiplex）。

合同对齐 `docs/client-api.md` / `packages/minibot-client`。

## 结构

```text
apps/ios/
  MinibotClient/     # Swift Package（协议层）
  MinibotApp/        # SwiftUI App
  scripts/generate_xcode_project.py
```

## 要求

- Xcode 15+（iOS 17）
- 可访问的 Gateway：默认 `https://bot.liuyidi.me`，或本机 `http://<局域网IP>:8766`

## 跑起来

```bash
# 协议层单测
cd apps/ios/MinibotClient && swift test

# 生成 / 刷新 Xcode 工程
python3 apps/ios/scripts/generate_xcode_project.py
open apps/ios/MinibotApp/MinibotApp.xcodeproj
```

在 Xcode 里选模拟器或真机 → Run。

设置页可改 Base URL / Gateway secret / Access Token（Keychain）。真机连本机 Gateway 时用 Mac 局域网 IP，并确保 Info.plist 已开 `NSAllowsLocalNetworking`。

### 鉴权说明

| 目标 | 怎么连 |
|------|--------|
| `https://bot.liuyidi.me`（默认） | 启动时走 mini-auth 登录页（邮箱 OTP / Demo）；也可用 Gateway secret |
| 本地 Gateway | 「服务器」把 Base URL 改成 `http://127.0.0.1:8766`（模拟器）或 `http://<Mac局域网IP>:8766`（真机）；本机 `MINIBOT_SERVER_REQUIRE_AUTH=false` 启动 |

本地启动示例：

```bash
cd minibot
MINIBOT_SERVER_REQUIRE_AUTH=false MINIBOT_SERVER_AUTH_PROVIDER=local \
  .venv/bin/minibot
```

## MVP 范围

- Sessions 列表 / 新建 / 删除
- 流式聊天、abort、reasoning 折叠、Markdown（[MarkdownUI](https://github.com/gonzalezreal/swift-markdown-ui) / GFM；源码 vendored 于 `apps/ios/Vendor/`）
- **开发者中心**（我的 → 关于 → 开发者中心）：设备能力目录 + AI Elements 组件预览
- 主题（system / light / dark）与「我的」设置面
- Gateway URL + optional secret / access token

已做：应用内 mini-auth 登录（邮箱 OTP + Demo；Google/GitHub 占位）。无 Access Token / Gateway secret 时进入 `LoginView`。

未做：HITL 审批 UI、工具调用卡片、OAuth 第三方登录；部分设备能力（NFC Capability、远程 APNs、Live Activity Widget、第三方支付/登录 SDK）需额外 entitlement / 扩展。
