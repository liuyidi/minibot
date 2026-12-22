# Phase 22 — 沙箱打穿证明（短计划骨架）

**状态：** 📝 已入学习深度轨 · 方案待 Phase 21 后展开  
**主计划：** [`../migration.md`](../migration.md)（学习深度轨 L2）  
**关联：** `sandbox/local.py`、`sandbox/e2b_backend.py`、`security/workspace_access.py`、`security/network.py`；可选对标 Phase 18 Backend 抽象  
**前置建议：** Phase 21 评测 harness 可用后，把打穿用例写成 `evals/cases` 的 `tags: [sandbox, security]`

---

## 一句话

不为「再接一个沙箱后端」，而为每个已有 backend 交付一份**可跑的攻击/逃逸清单 + 拦/没拦对照表 + Dev UI/脚本演示**。

---

## 目标

| 项 | 说明 |
|----|------|
| 威胁模型一页 | 信任边界：模型 → tool → sandbox → host |
| 攻击清单 | 路径穿越、读 `~/.ssh`、任意出网、环境变量泄漏、超时失控、子进程残留等 |
| Backend 矩阵 | `local` / `local+bwrap` / `e2b` 各跑同一清单 |
| 证明物 | 对照表 + 自动化（优先挂 evals 或 `tests/test_sandbox_pierce.py`） |
| Insight | `/ui/sandbox-pierce.html` 或扩展 `runtime.html`：正常 exec vs 拒绝路径 |

## 非目标

- 自研新隔离内核 / 追平 DeerFlow K8s provisioner  
- 保证「绝对不可逃逸」（要诚实记录剩余风险）

## 子步骤（开工前再拆细）

1. **22.1** 写威胁模型与清单（文档先行）  
2. **22.2** local 清单自动化  
3. **22.3** bwrap（若可用）对照  
4. **22.4** e2b 对照（可标 `@optional` / 需凭证）  
5. **22.5** Dev UI 正常 + 异常演示  

## 验收

能讲清：拦了什么、故意没拦什么、验证方式是什么；同清单换 backend 结果可复现。
