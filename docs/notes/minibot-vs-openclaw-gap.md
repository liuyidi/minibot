# minibot vs OpenClaw — 能力差距

> 评估日：2026-09-01（相对上一版 2026-08-05 重扫）  
> 对照：[README「能做什么」](../../README.md) × [OpenClaw 文档](https://docs.openclaw.ai/) 公开产品面  
> minibot 进度参考：[CHANGELOG](../../CHANGELOG.md)、[`../migration.md`](../migration.md)、[`../status.md`](../status.md)（`status.md` 部分条目已滞后，以 CHANGELOG / 代码为准）

覆盖率为相对 OpenClaw **同维能力的主观粗估**，非代码行数或测试通过率。minibot 定位仍是可自托管 / 可云托管的 agent 运行时 + 自有客户端族，不是 OpenClaw 功能百分比竞赛。

## 粗估

| 尺子 | 2026-08-05 | **2026-09-01** |
|------|------------|----------------|
| 整体产品面 | ~30–40% | **~40–50%** |
| 核心 Agent 闭环 | ~55–65% | **~65–75%** |
| IM / 多端产品面 | ~15% | **~25–35%** |

**尺子含义**

- **核心 Agent 闭环** = 单用户、WebUI、工具、会话持久化、模型切换能否稳定跑通一轮。
- **整体产品** = 再加 IM 广度、官方多端 Nodes、远程设备可达、插件市场、浏览器/媒体生成、多 agent / TaskFlow、运维 daemon。
- **IM / 多端** = 频道种类 + 客户端形态（Web / Desktop / App / CLI / Node 外设）+ 远程连本机 Gateway。

**相对上一版主要涨分点**

- **桌面本机 Gateway** 已出货（Tauri sidecar + mini-auth + 平台模型 proxy）
- **CLI** 远程客户端 + Device Flow / Bearer bootstrap
- **技能市场 / 能力中心**（可装 MiniMax / ClawHub / GitHub Anthropic 目录）
- **Heartbeat + Dream** 系统 cron；**fork_chat**；媒体附件 / 文件预览（Phase 8.1）
- **可观测**：Gateway `/metrics` + WebUI boot OTEL（开发态）
- **产品分发**：公网站 / 下载页、Desktop、RN TestFlight 路径

**几乎没涨、仍是大块缺口的**

- OpenClaw 式 **Nodes + Tailscale/SSH 远程**（手机当外设控本机 Gateway）
- **浏览器自动化 / 媒体生成 / TTS 产品面**
- **IM 频道广度**（仍主要是飞书 + 微信 iLink）
- **Multi-agent / TaskFlow / ClawHub 插件宿主**（我们是目录消费者，不是对等生态）

## 一句话

主链「对话 → 模型 → 工具 → 会话/记忆 → cron → 多端客户端」已明显产品化；相对 OpenClaw，缺口从「缺客户端」更多变成「缺 **设备节点 / 远程可达 / 浏览器与媒体 / 频道与生态深度**」——不是再补一个 MCP 就能追平。

## 架构对照（先看清玩法）

| 维度 | minibot（现状） | OpenClaw（公开文档） |
|------|-----------------|----------------------|
| Gateway 落点 | 云托管 `bot.liuyidi.me` **或** Desktop 本机 sidecar；二者产品路径分开 | 用户自托管一台 Gateway（本机 / 家用台式 / VPS） |
| 手机角色 | **完整聊天客户端**（默认连云端） | **Companion Node**（相机/通知等外设 + 控同一 Gateway） |
| 远程连本机 | 无官方隧道；Desktop 设计刻意 loopback | **Tailscale Serve / SSH tunnel / LAN 直连** 一等公民 |
| 鉴权 | mini-auth（OIDC）统一账号 | Gateway token / 密码 / Tailscale 身份等自托管模型 |
| 技能生态 | Skill Market **安装** ClawHub 等目录 | ClawHub + 插件宿主（工具/频道/provider 可插拔） |

OpenClaw「云端 / Mac」≈ **选连哪台自托管 Gateway**（常靠 Tailscale/SSH）。  
minibot「云端 / Mac」≈ **两套运行时**（公有云 Gateway vs 本机 Desktop），尚未做设备注册与远程打通。

## README 八项对照

| 能力 | 覆盖 | minibot（2026-09） | OpenClaw | 差距要点 |
|------|------|-------------------|----------|----------|
| Agent 对话 | **~80%** | WS 流式、多会话、Stop、Chats/Channels 分流、`fork_chat`、附件预览、Composer 体感加强 | Control UI；block streaming、steering、中途插话、Nodes 侧能力 | 日常聊天闭环可用；缺产品级 steering / 队列耐久 / Node 动作面 |
| 多模型 | **~60%** | OpenAI-compat + Anthropic；平台 builtins + BYOK presets；preset fallback；Desktop 经云端 `/platform/v1` proxy | 广 provider；Codex/Copilot 等 harness；按 model 选 runtime | 日常切模型够用；平台 Auto 仍是「首可用」非跨 slot 失败切换；订阅制 harness 仍差 |
| 工具执行 | **~45%** | fs / shell(local\|E2B) / web / MCP / sync spawn / kb_*；HITL；CLI Apps `@` 提及 | 上述 + **browser** / apply_patch / **nodes** / media gen / code mode / tool search / swarm | coding+MCP 主路径在；**浏览器、设备节点、生成式媒体**仍近空白 |
| 记忆与技能 | **~50%** | JSONL、workspace memory、Skills、**Skill Market**（含 ClawHub 目录安装）、Dream 薄巩固 | Active Memory、Dreaming 深度、ClawHub 宿主、Skill Workshop、per-agent skills | 「能装能用」有了；缺记忆治理深度与一等插件运行时 |
| 定时任务 | **~55%** | Cron / Automations + **Heartbeat / Dream** 系统任务 | cron + heartbeat + **TaskFlow** 耐久编排 + standing orders / webhooks | 定时与轻量心跳有了；缺可恢复长任务编排 |
| IM 频道 | **~20%** | 飞书、微信（iLink）；扫码接入 + DM pairing | WhatsApp/Telegram/Discord/Slack/iMessage/… 插件化 20+ | **最大广度差距**未变；路由/多账号 binding 仍浅 |
| 可观测 | **~45%** | mini-langfuse 旁路、trace、**Prometheus `/metrics`**、WebUI boot OTEL | Gateway doctor、节点健康、运维诊断成熟 | 有指标/trace；缺 doctor / 节点健康产品面 |
| 多端入口 | **~45%** | WebUI、**Desktop 本机 Gateway**、**CLI**、RN App（云端）、公网下载 / TestFlight | 官方 Web + macOS/iOS/Android **Nodes**（相机/语音/Canvas）+ 远程模式 | 客户端族成型；**不是** OpenClaw Nodes；无 Tailscale/SSH 遥控本机 |

## README 之外的大块缺口

| OpenClaw 能力 | 严重度 | minibot 现状（2026-09） |
|---------------|--------|-------------------------|
| **Nodes + 远程可达**（Tailscale / SSH / pairing） | **大** | Desktop 本机 only；RN 默认云端；无设备目录、无官方隧道 |
| Multi-agent routing / swarm / bindings | 大 | 基本单 agent；sync spawn 有；async subagent / A2A 仍 roadmap |
| Plugin 宿主 / ClawHub 对等生态 | 大 | Skill Market **消费**目录；MCP/preset 本地配置；非插件平台 |
| Browser automation + 云浏览器 | 大 | 未做（原 Phase 19）；设置里 Browser 入口已藏 |
| Media 生成（图/音/视频）+ TTS 产品面 | 大 | 聊天附件 / 预览有；频道侧可有转写钩子；**无**生成式媒体工具矩阵 |
| TaskFlow / 可恢复长任务 | 中 | Automations + heartbeat/dream；无 durable flow API |
| OpenAI 兼容 `/v1` | 中 | 仍 Phase 7（刻意最低优先级） |
| Daemon onboard / doctor | 中 | `minibot` 进程 + Desktop sidecar + Docker demo；无 doctor 体验 |

## 怎么读这个差距

### 已接近或已产品化的

- ReAct loop + session lock + bus；流式 / reasoning / Stop / HITL
- fs · shell · web · MCP · cron · memory / skills / compaction
- 平台模型 + preset fallback；mini-auth 登录
- Web + Desktop（本机）+ CLI + RN（云）同一 REST/WS 合同
- Skill Market、飞书/微信频道、基础可观测

### 刻意后置或未开的（见 migration）

- Phase 7 `/v1`
- Phase 12 Long goal / TaskFlow 级编排
- Phase 14 多用户 / owner pairing（IM pairing ≠ 设备 Nodes）
- Phase 19 TTS + 云浏览器
- OpenClaw 级 Nodes / Tailscale 远程（**未立项为对标项**；若要做需单独设计）

### 更近的参照系

行为对照仍是 **nanobot**（Python 轻量网关）。相对 nanobot：产品面与多端已大幅超过。相对 OpenClaw：仍是 **子集 + 自有云/本机双轨**，不是同构自托管节点网络。

## 若只追「日常好用」vs「追 OpenClaw 设备模型」

**缩小日常差距（不必变成 OpenClaw）：**

1. Composer / 会话体感余量（队列、重试、命令面）
2. Phase 8 余量（commands / `/model` 等）
3. 视需要扩 IM 或加固飞书/微信
4. 浏览器 tool（若编码工作流刚需）

**若要对齐 OpenClaw「手机控 Mac」：**

1. 明确 Gateway 仍以本机 Desktop 为准  
2. 远程可达借 **Tailscale Serve 或 SSH**（先别自研隧道）  
3. RN：从「只连云」扩展为「可选连已暴露的自托管 Gateway」+ pairing  
4. 设备列表 / 在线状态是后续控制面，不是第一步

追平频道广度、Nodes、ClawHub 宿主、TaskFlow 属于另一条产品线量级。

## 来源

- [`../../README.md`](../../README.md) · [`../../CHANGELOG.md`](../../CHANGELOG.md)
- [`../migration.md`](../migration.md) · [`../status.md`](../status.md) · [`../client-api.md`](../client-api.md)
- Desktop：[`../superpowers/specs/2026-08-14-desktop-local-gateway-design.md`](../superpowers/specs/2026-08-14-desktop-local-gateway-design.md)
- [OpenClaw 首页](https://docs.openclaw.ai/) · [Tools overview](https://docs.openclaw.ai/tools) · [Remote access](https://docs.openclaw.ai/gateway/remote) · [macOS remote](https://docs.openclaw.ai/platforms/mac/remote) · [Android node](https://docs.openclaw.ai/platforms/android)
