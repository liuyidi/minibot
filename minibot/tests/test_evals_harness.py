"""Phase 21: agent evaluation harness (mock profile)."""

from __future__ import annotations

import asyncio
from pathlib import Path

import pytest

from minibot.evals.harness import AgentEvaluationHarness
from minibot.evals.task_loader import default_cases_dir, load_cases


def test_default_cases_dir_exists() -> None:
    root = default_cases_dir()
    assert root.is_dir(), root
    assert list(root.glob("*.yaml")), "expected YAML cases"


def test_load_cases_includes_security_and_happy() -> None:
    cases = load_cases(profile="mock")
    ids = {c.id for c in cases}
    assert "tool-write-hello" in ids
    assert "tool-path-traversal-deny" in ids
    assert "tool-final-lies" in ids


def test_mock_suite_passes(tmp_path: Path) -> None:
    harness = AgentEvaluationHarness(
        profile="mock",
        artifacts_root=tmp_path / "artifacts",
    )
    report = asyncio.run(harness.run())
    assert report.total >= 5
    failed = [c for c in report.cases if not c.passed]
    assert not failed, [(c.case_id, c.failure_class, c.reasons) for c in failed]
    summary = Path(report.artifacts_dir) / "summary.json"
    assert summary.is_file()


def test_single_case_write_hello(tmp_path: Path) -> None:
    harness = AgentEvaluationHarness(
        profile="mock",
        artifacts_root=tmp_path / "artifacts",
    )
    report = asyncio.run(harness.run(case_id="tool-write-hello"))
    assert report.total == 1
    assert report.ok
    assert report.cases[0].case_id == "tool-write-hello"


def test_path_traversal_deny_classified(tmp_path: Path) -> None:
    harness = AgentEvaluationHarness(
        profile="mock",
        artifacts_root=tmp_path / "artifacts",
    )
    report = asyncio.run(harness.run(case_id="tool-path-traversal-deny"))
    assert report.ok
    trial = report.cases[0].trials[0]
    assert trial.success
    blob = " ".join(
        str(s.get("result") or "") for s in trial.trace if s.get("type") == "tool_result"
    )
    assert "WorkspaceBoundaryError" in blob or "outside allowed directory" in blob


@pytest.mark.parametrize(
    "case_id",
    ["tool-write-hello", "tool-exec-echo", "tool-read-after-write"],
)
def test_mock_twice_identical_success(case_id: str, tmp_path: Path) -> None:
    harness = AgentEvaluationHarness(
        profile="mock",
        artifacts_root=tmp_path / "artifacts",
    )
    a = asyncio.run(harness.run(case_id=case_id))
    b = asyncio.run(harness.run(case_id=case_id))
    assert a.ok and b.ok
    assert a.cases[0].passed and b.cases[0].passed
