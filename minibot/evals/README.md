# minibot evals

Agent evaluation harness（Phase 21）。架构对齐 AgentGuide：Task → Environment → Agent → Engine → Grader → Report。

## 跑

```bash
cd minibot
python -m minibot.evals run --profile mock
python -m minibot.evals run --case tool-write-hello --profile mock
python -m minibot.evals run --tags security --profile mock
```

产物：`evals/artifacts/<run_id>/summary.json` + `report.md`。

## 题集

`evals/cases/*.yaml` — 见 [`docs/phases/phase-21-eval-harness.md`](../../docs/phases/phase-21-eval-harness.md)。

## Dev UI

`/ui/evals.html` — 题列表、跑 mock、看 failure_class。

## 边界

- 不是 `minibot.utils.evaluator`（heartbeat 通知门禁）
- mock 失败不标 `model`；`expect_fail` 用于「故意判挂」的边界题
