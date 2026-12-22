# Phase 23 — Durable run + Async spawn（短计划骨架）

**状态：** 📝 已入学习深度轨 · 合并推进 Phase 2.5 与「会话≠执行」最小切片  
**主计划：** [`../migration.md`](../migration.md)（学习深度轨 L3）  
**关联：** [`phase-1.5-subagent.md`](./phase-1.5-subagent.md) §1.5B、[`migration.md` Phase 2.5](../migration.md)、[`migration.md` Phase 12](../migration.md)、[`../roadmap/minibot-cursor-style-architecture.md`](../roadmap/minibot-cursor-style-architecture.md)  
**对照：** DeerFlow checkpoint/lease（对齐分层，不抄 LangGraph）

---

## 一句话

把「一次对话回合」和「一次可观察的执行」拆开：`run_id` 可中断/失败标记；`spawn` 可后台跑完再回注主 session——仍保持单进程 JSONL，不上多 worker。

---

## 与现有 Phase 的关系

| 已有条目 | 本 Phase 如何吃掉 |
|----------|-------------------|
| **Phase 2.5** Async Subagent | 作为 **23.A**：`SubagentManager` + 回注 + 并发上限 + Dev UI 子树 |
| **Phase 12** Long goal | **不整包做完**；只取「goal/run 状态可挂在 run 上」的最小集，完整 goal 面板仍可后置 |
| Cursor-style v2 | 本 Phase = 个人 runtime 可承受的最小 durable；多 worker/lease 仍属 v2 远期 |

Checklist 上：完成 23.A 后可勾 Phase 2.5；23.B 达标后在 Phase 12 标注「run 骨架已有 / goal UX 未做」。

---

## 目标

### 23.A — Async spawn（原 2.5）

- 后台 `asyncio.Task`；先返回「已启动」  
- 完成后 inject 主 session  
- `max_concurrent`；状态 `running / done / error`  
- Dev UI：parent → children 树  

### 23.B — Run 与 Session 分离（最小 durable）

- 每次 `handle_turn`（及子 agent）分配 `run_id`  
- 持久化 run 摘要：`status=running|succeeded|failed|aborted`、起止时间、error  
- Stop / 进程重启后：至少能**读到**未完成 run 并标 failed/aborted（不做跨进程 resume 也可先声明）  
- WS/Dev UI 能按 `run_id` 看状态（可与现有 `goal_status` 区分：`goal_status` 偏 UI 忙闲，`run` 偏执行记录）

## 非目标（本 Phase）

- Postgres checkpoint、多 worker lease 抢占  
- 完整 TaskFlow / sustained goal 面板（Phase 12 余量）  
- A2A 协议（见 `roadmap/a2a-agents.md`）

## 验收

1. 主轮派发子任务后立刻可继续聊；子完成后续轮可见汇总  
2. 能指出某个 `session_id` 下有哪些 `run_id` 及终态  
3. 两分钟能讲清：为什么个人助手可以 JSONL+单进程，何时必须上 DeerFlow 级恢复  

## 开工门槛

开写代码前补一页「状态机图 + 存储文件布局（`~/.minibot/runs/` 或 JSONL 旁路）」；并写明与 session lock 的交互（子 run 是否占用父 session lock）。
