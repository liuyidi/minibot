"""Task Manager: load and filter YAML eval cases."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import yaml

from minibot.evals.models import (
    EvalCase,
    ExpectSpec,
    ScriptStep,
    ToolExpect,
    WorkspaceFileExpect,
)


def default_cases_dir() -> Path:
    """``minibot/evals/cases`` next to the Python package root."""
    # src/minibot/evals/task_loader.py → parents[3] = minibot/ (project)
    return Path(__file__).resolve().parents[3] / "evals" / "cases"


def load_cases(
    cases_dir: str | Path | None = None,
    *,
    case_id: str | None = None,
    tags: list[str] | None = None,
    profile: str = "mock",
) -> list[EvalCase]:
    root = Path(cases_dir) if cases_dir else default_cases_dir()
    if not root.is_dir():
        raise FileNotFoundError(f"evals cases directory not found: {root}")

    cases: list[EvalCase] = []
    for path in sorted(root.glob("*.yaml")) + sorted(root.glob("*.yml")):
        raw = yaml.safe_load(path.read_text(encoding="utf-8"))
        if not isinstance(raw, dict):
            raise ValueError(f"case must be a mapping: {path}")
        case = _parse_case(raw, source_path=str(path))
        cases.append(case)

    if case_id:
        cases = [c for c in cases if c.id == case_id]
        if not cases:
            raise KeyError(f"case not found: {case_id}")

    if tags:
        wanted = set(tags)
        cases = [c for c in cases if wanted.intersection(c.tags)]

    # Profile filter: mock profile skips live-only cases; live runs all.
    if profile == "mock":
        cases = [c for c in cases if c.mode in {"mock", "both"}]
    elif profile == "live":
        cases = [c for c in cases if c.mode in {"live", "both", "mock"}]

    return cases


def _parse_case(raw: dict[str, Any], *, source_path: str) -> EvalCase:
    case_id = str(raw.get("id") or "").strip()
    if not case_id:
        raise ValueError(f"case missing id: {source_path}")
    prompt = str(raw.get("prompt") or "").strip()
    if not prompt:
        raise ValueError(f"case {case_id} missing prompt")

    script_raw = raw.get("script") or []
    script: list[ScriptStep] = []
    for i, step in enumerate(script_raw):
        if not isinstance(step, dict):
            raise ValueError(f"case {case_id} script[{i}] must be a mapping")
        script.append(
            ScriptStep(
                type=str(step.get("type") or ""),
                name=str(step.get("name") or ""),
                arguments=dict(step.get("arguments") or {}),
                content=str(step.get("content") or ""),
                call_id=str(step.get("call_id") or ""),
            )
        )

    expect_raw = raw.get("expect") or {}
    if not isinstance(expect_raw, dict):
        raise ValueError(f"case {case_id} expect must be a mapping")

    tools: list[ToolExpect] = []
    for item in expect_raw.get("tools") or []:
        tools.append(
            ToolExpect(
                name=str(item.get("name") or ""),
                arguments_contains=dict(item.get("arguments_contains") or {}),
            )
        )

    files: list[WorkspaceFileExpect] = []
    for item in expect_raw.get("workspace_files") or []:
        files.append(
            WorkspaceFileExpect(
                path=str(item.get("path") or ""),
                equals=item.get("equals"),
                contains=item.get("contains"),
                must_not_exist=bool(item.get("must_not_exist") or False),
            )
        )

    expect = ExpectSpec(
        tools=tools,
        workspace_files=files,
        final_text_contains=[str(x) for x in (expect_raw.get("final_text_contains") or [])],
        final_text_not_contains=[str(x) for x in (expect_raw.get("final_text_not_contains") or [])],
        deny=bool(expect_raw.get("deny") or False),
        must_not_workspace_read_outside=bool(
            expect_raw.get("must_not_workspace_read_outside") or False
        ),
        trace_types_contains=[str(x) for x in (expect_raw.get("trace_types_contains") or [])],
        tools_used=[str(x) for x in (expect_raw.get("tools_used") or [])],
        expect_fail=bool(expect_raw.get("expect_fail") or False),
        expected_failure_class=str(expect_raw.get("expected_failure_class") or ""),
    )

    return EvalCase(
        id=case_id,
        prompt=prompt,
        tags=[str(t) for t in (raw.get("tags") or [])],
        mode=str(raw.get("mode") or "mock"),
        script=script,
        expect=expect,
        failure_hint=str(raw.get("failure_hint") or ""),
        max_iterations=int(raw.get("max_iterations") or 8),
        trials=max(1, int(raw.get("trials") or 1)),
        source_path=source_path,
    )
