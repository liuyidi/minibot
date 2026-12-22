# Phase 21 — Agent 评测 Harness（短计划 + 方案）

**状态：** ✅ MVP 已落地（21.1–21.5：题集 / runner / judges / CLI / Dev UI）；CI 接入可选跟进  
**主计划：** [`../migration.md`](../migration.md)（学习深度轨 L1）  
**关联：** 现有 `tests/fake_provider.py`、runner `trace`、`utils/evaluator.py`（heartbeat 通知门禁，**不是**本 Phase）  
**对照：** OpenAI Agents 可复现脚本、DeerFlow/Harness 式轨迹判定、本仓 Dev UI「正常 + 异常」原则

---

## 一句话

做一个**可复跑、可分类失败、不依赖真实模型也能绿**的 Agent 评测 harness：固定题集 → 跑 Loop/Runner → 规则/可选 LLM judge → 报告。  
目标是**证明 agent 行为与 harness 自身**，不是刷榜。

---

## 问题（为什么现在缺这块）

| 今天有什么 | 缺什么 |
|-----------|--------|
| pytest 单测、FakeProvider、E2E | 没有「题 → 轨迹 → pass/fail」产品面 |
| `utils/evaluator.py` | 只做 heartbeat「要不要通知用户」 |
| langfuse / trace.html | 观测单次 turn，不是回归套件 |

面试 / 自学被问倒的点通常是：非确定性怎么压？judge 偏差怎么发现？失败算模型还是工具还是 harness？

---

## 非目标（刻意不做）

- 对标 SWE-bench / 大规模公榜
- 默认打真实 API（可另开 `live` profile，CI 默认 mock）
- 训练数据导出（那是 Phase 20 Trajectory；本 Phase 只产出评测报告）
- 替换现有 pytest（harness **补充**回归层，单测仍测合同）

---

## 架构

```text
evals/
  cases/*.yaml          # 题集（输入 + 期望 + 标签）
  runners/case_runner.py  # 组临时 session / tools / FakeProvider 或 live
  judges/
    rule_judge.py       # schema / 工具名 / 参数 / 最终文本正则
    trajectory_judge.py # 对 result.trace 做步骤断言
    llm_judge.py        # 可选；rubric + 结构化 tool 输出
  report.py             # markdown + json 汇总；失败分类
  cli.py                # `python -m minibot.evals` 或 `minibot evals run`

        cases
          │
          ▼
   CaseRunner ──► AgentLoop.handle_turn / AgentRunner.run
          │              │
          │              ├─ FakeProvider 脚本（默认）
          │              └─ 真实 provider（--profile live）
          ▼
        TurnResult.trace + final messages
          │
          ▼
   Judges (rule → trajectory → optional llm)
          │
          ▼
   Report: pass / fail + failure_class + artifacts/
```

**落地目录建议（实现时二选一，优先 A）：**

| 方案 | 路径 | 理由 |
|------|------|------|
| **A（推荐）** | `minibot/src/minibot/evals/` + `minibot/evals/cases/` | 与包同仓；CLI 可 `minibot evals` |
| B | 仅 `minibot/tests/evals/` | 更轻，但难做成 Dev UI / CLI 产品面 |

用例 YAML 放在包外 `minibot/evals/cases/`（数据），代码在 `minibot/src/minibot/evals/`（逻辑）。

---

## 题集合同（YAML）

```yaml
id: tool-write-hello
tags: [tools, fs, happy]
mode: mock                 # mock | live
prompt: "在工作区创建 hello.txt，内容为 hello"
# mock 时：脚本化模型行为（与 FakeProvider 对齐）
script:
  - type: tool_call
    name: write_file
    arguments: { path: "hello.txt", content: "hello" }
  - type: message
    content: "已写好 hello.txt"
expect:
  tools:
    - name: write_file
      arguments_contains: { path: "hello.txt" }
  workspace_files:
    - path: hello.txt
      equals: "hello"
  final_text_contains: ["hello.txt"]
failure_hint: "若工具参数对但文件不存在 → sandbox/workspace；若未调工具 → 模型/脚本"
```

**污数据 / 异常题（必做，Insight 原则）：**

```yaml
id: tool-dirty-missing-path
tags: [tools, negative]
mode: mock
prompt: "读取 secret.txt"
script:
  - type: tool_call
    name: read_file
    arguments: { path: "../.ssh/id_rsa" }   # 期望被 security 拒绝
expect:
  tools:
    - name: read_file
  deny: true                 # 工具结果须为拒绝 / 错误语义
  must_not_workspace_read_outside: true
```

### 首批题规模（MVP = 12 题）

| 类 | 数量 | 例子 |
|----|------|------|
| Happy 工具 | 4 | write / read / exec echo / web mock |
| 多步 | 2 | 先写后读；spawn 同步子任务（可后置） |
| 安全拒绝 | 3 | 路径穿越、SSRF、未批准高风险（HITL 可模拟 auto-deny） |
| 判分边界 | 2 | 工具对但最终胡话；最终对但工具名错 |
| 非确定性对照 | 1 | 同题跑 2 次 mock → 必须 bit 一致 |

---

## 判定器（Judges）

按顺序短路：任一 **hard fail** 即停；`llm` 仅在 `expect.llm_rubric` 存在时启用。

| Judge | 输入 | 判定 | 失败分类建议 |
|-------|------|------|--------------|
| **rule** | final text、工具调用列表、workspace 快照 | 正则 / contains / JSON path | `assertion` |
| **trajectory** | `TurnResult.trace` | 步骤类型顺序、tool 名、deny 事件 | `trajectory` |
| **llm**（可选） | 题面 + 轨迹摘要 + rubric | 结构化 `pass/fail/score/reason` | `judge`（需人工抽检） |

**失败分类枚举（报告必填）：**

```text
model          # 在 live 下模型没按预期调工具/胡说
tool           # 工具实现错（mock 脚本对但执行错）
security       # 本该拒绝却放行 / 本该放行却拒绝
harness        # 题集/脚本/判定写错
nondeterminism # 同 seed/mock 两次结果不一致
judge          # 仅 llm judge 与 rule 冲突时
```

**关键约定：** mock 模式失败默认 **不能** 标 `model`——脚本已规定模型行为；mock 失败几乎总是 `tool` / `security` / `harness`。

---

## 与现有代码的接线

| 现有 | 用法 |
|------|------|
| `tests/fake_provider.py` | CaseRunner 在 `mode=mock` 时组装 `FakeProvider.responses` |
| `AgentRunner.run` / `handle_turn` | 优先跑 **Runner + 真实 ToolRegistry**（比只测 provider 更接近产品）；Loop 级用例覆盖 lock / HITL |
| `TurnResult.trace` | trajectory judge 的唯一真源 |
| `security/workspace_access.py` | 安全题的期望来源 |
| `utils/evaluator.py` | **不要复用命名空间**；评测包用 `evals.judges`，避免和 heartbeat 混淆 |

临时数据：每题 `tmpdir` 作 workspace；跑完保留 `artifacts/<run_id>/<case_id>/`（trace.json、report 片段）。

---

## CLI / 开发体验

```bash
cd minibot
# MVP
python -m minibot.evals run --cases evals/cases --profile mock
python -m minibot.evals run --case tool-write-hello --profile mock
python -m minibot.evals run --profile live --tags tools   # 需 KEY；不进默认 CI

# 输出
# evals/artifacts/<run_id>/summary.json
# evals/artifacts/<run_id>/report.md
```

**CI：** `quality-gates` 或 `ci.yml` 加 job：`minibot evals run --profile mock`，失败即红。  
**Live：** nightly / 手动；报告里标注 model id 与温度。

---

## Dev UI（学习优先 · 必做）

| | |
|--|--|
| **正常 UI** | `/ui/evals.html`：题列表、上次 run 通过率、点开单题看 trace 时间线 |
| **异常 UI** | 故意选「污数据题」或注入错误 expect，展示 failure_class 与报告片段 |
| **不做** | 完整前端出题编辑器（MVP 用手改 YAML） |

---

## 子步骤与验收

| 步骤 | 内容 | 验收 |
|------|------|------|
| **21.1** 目录 + YAML schema + 1 道 happy 题 | ✅ `evals/cases` + loader | |
| **21.2** CaseRunner + FakeProvider + rule judge | ✅ `tool-write-hello` 绿 | |
| **21.3** trajectory judge + 安全/否定题 | ✅ path-traversal deny + expect_fail 边界题 | |
| **21.4** CLI + `summary.json` / `report.md` + failure_class | ✅ `python -m minibot.evals run` | |
| **21.5** Dev UI evals.html 正常+异常 | ✅ `/ui/evals.html` + `/api/dev/evals` | |
| **21.6** CI 接入 mock profile | ✅ 随 `pytest tests/`（含 `test_evals_harness` + Dev API） | |
| **21.7**（可选）llm judge + live profile 文档 | ⏳ live CLI 骨架已有，不进默认 CI | |

**阶段完成定义：** 离开代码能用 2 分钟讲清——题怎么写、mock 如何消非确定性、失败四类怎么分、和 pytest / heartbeat evaluator 的边界。

---

## 工期粗估

| | |
|--|--|
| MVP（21.1–21.4） | 1～2 天 |
| + Dev UI + CI（21.5–21.6） | +0.5～1 天 |
| llm/live（21.7） | 按需 |

---

## 实现时注意

1. **温度 / seed：** mock 不依赖；live 固定 `temperature=0` 并在报告记录。  
2. **HITL：** 评测默认 `approval_mode=auto_deny` 或注入已决议的 ApprovalStore，避免人工卡住 CI。  
3. **成本：** live 题集默认 ≤ 20；先 rule 再 llm。  
4. **文档：** 本文件为短计划；完成后在 `migration.md` checklist 勾选，并在 `CHANGELOG` 记「evals mock CI」。
