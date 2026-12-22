# minibot HarmonyOS

ArkTS / ArkUI 客户端：对接 minibot Gateway（`bootstrap` + REST sessions + WS multiplex）。

合同对齐 `docs/client-api.md` / `packages/minibot-client` / `apps/ios` / `apps/android`。

## 结构

```text
apps/harmony/
  minibot_client/   # ArkTS 协议层（对应 apps/ios/MinibotClient、apps/android/minibot-client）
  entry/            # ArkUI App（对应 MinibotApp / app）
  AppScope/
```

| iOS / Android | HarmonyOS |
|---------------|-----------|
| `MinibotClient/` / `minibot-client/` | `minibot_client/` |
| `Features/{Auth,Sessions,Chat,Settings,Devices}` | `entry/.../features/{auth,sessions,chat,settings,devices}` |
| `Services/{AppModel,PreferencesStore,MiniAuthClient}` | `entry/.../services/` |
| `Theme/` | `entry/.../theme/` |

## 要求

- DevEco Studio 5.0+（HarmonyOS NEXT / API 12+）
- 可访问的 Gateway：默认 `https://bot.liuyidi.me`，或本机（模拟器 `http://127.0.0.1:8766`，真机局域网 IP `:8766`）

## 跑起来

```bash
# DevEco Studio：File → Open → apps/harmony → 选模拟器/真机 → Run entry

# 或命令行（需本机已装 DevEco / SDK；若环境有坏掉的 HTTP_PROXY，先 unset）
cd apps/harmony
ohpm install
hvigorw assembleHap -p product=default -p buildMode=debug
# 产物：entry/build/default/outputs/default/*.hap
```

首次在 DevEco 打开时会提示配置自动签名（`signingConfigs`）；未签名也能编出 debug HAP，真机安装需签名。

设置页可改 Base URL / Gateway secret / Access Token（Preferences 持久化）。真机连本机 Gateway 时用电脑局域网 IP。

### 鉴权说明

| 目标 | 怎么连 |
|------|--------|
| `https://bot.liuyidi.me`（默认） | 启动时走 mini-auth 登录页（邮箱 OTP / Demo）；也可用 Gateway secret |
| 本地 Gateway | 「服务器」把 Base URL 改成 `http://127.0.0.1:8766`（模拟器）或 `http://<电脑局域网IP>:8766`（真机）；本机 `MINIBOT_SERVER_REQUIRE_AUTH=false` 启动 |

本地启动示例：

```bash
cd minibot
MINIBOT_SERVER_REQUIRE_AUTH=false MINIBOT_SERVER_AUTH_PROVIDER=local \
  .venv/bin/minibot
```

## MVP 范围

- Sessions 列表 / 新建 / 左滑删除 / 流式聊天、abort、reasoning
- Chat 建议 chips、相册图片附件（data URL → WS media）
- 底部 Tab：对话 / 我的（设备目录在「我的 → 设备管理 / 开发者中心」）
- 主题包（Mini / Claude / Codex）与外观（system / light / dark）、「我的」设置面
- 开发者中心（设备目录入口 + AI Elements gallery）
- Gateway URL + optional secret / access token
- 应用内 mini-auth 登录（邮箱 OTP + Demo；Google / GitHub 占位）

未做：HITL 审批 UI、完整工具调用卡片、Markdown 富渲染、OAuth 真接入；部分设备能力需额外权限 / Kit。
