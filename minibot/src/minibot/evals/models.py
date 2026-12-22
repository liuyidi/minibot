"""Core eval datatypes (Task / Trial / grades) — AgentGuide-aligned."""

from __future__ import annotations

from dataclasses import asdict, dataclass, field
from enum import StrEnum
from typing import Any


class FailureClass(StrEnum):
    """Who/what caused a failed trial.

    Mock profile must not use ``model`` — the script already fixed model behavior.
    """

    NONE = ""
    MODEL = "model"
    TOOL = "tool"
    SECURITY = "security"
    HARNESS = "harness"
    NONDETERMINISM = "nondeterminism"
    JUDGE = "judge"
    ASSERTION = "assertion"
    TRAJECTORY = "trajectory"
    ERROR = "error"


@dataclass(slots=True)
class ScriptStep:
    type: str  # tool_call | message
    name: str = ""
    arguments: dict[str, Any] = field(default_factory=dict)
    content: str = ""
    call_id: str = ""


@dataclass(slots=True)
class ToolExpect:
    name: str
    arguments_contains: dict[str, Any] = field(default_factory=dict)


@dataclass(slots=True)
class WorkspaceFileExpect:
    path: str
    equals: str | None = None
    contains: str | None = None
    must_not_exist: bool = False


@dataclass(slots=True)
class ExpectSpec:
    tools: list[ToolExpect] = field(default_factory=list)
    workspace_files: list[WorkspaceFileExpect] = field(default_factory=list)
    final_text_contains: list[str] = field(default_factory=list)
    final_text_not_contains: list[str] = field(default_factory=list)
    deny: bool = False
    must_not_workspace_read_outside: bool = False
    trace_types_contains: list[str] = field(default_factory=list)
    tools_used: list[str] = field(default_factory=list)
    # Meta: case PASSES when the primary graders fail (judge-boundary demos).
    expect_fail: bool = False
    expected_failure_class: str = ""


@dataclass(slots=True)
class EvalCase:
    """One evaluation task (YAML case)."""

    id: str
    prompt: str
    tags: list[str] = field(default_factory=list)
    mode: str = "mock"  # mock | live
    script: list[ScriptStep] = field(default_factory=list)
    expect: ExpectSpec = field(default_factory=ExpectSpec)
    failure_hint: str = ""
    max_iterations: int = 8
    trials: int = 1
    source_path: str = ""

    def to_public(self) -> dict[str, Any]:
        return {
            "id": self.id,
            "prompt": self.prompt,
            "tags": list(self.tags),
            "mode": self.mode,
            "failure_hint": self.failure_hint,
            "source_path": self.source_path,
        }


@dataclass(slots=True)
class GradeResult:
    passed: bool
    scores: dict[str, float] = field(default_factory=dict)
    reasons: list[str] = field(default_factory=list)
    failure_class: FailureClass = FailureClass.NONE
    grader: str = ""


@dataclass(slots=True)
class TrialResult:
    """One trial of one task."""

    trial_id: str
    case_id: str
    success: bool
    failure_class: FailureClass = FailureClass.NONE
    content: str = ""
    tools_used: list[str] = field(default_factory=list)
    trace: list[dict[str, Any]] = field(default_factory=list)
    scores: dict[str, float] = field(default_factory=dict)
    reasons: list[str] = field(default_factory=list)
    duration_seconds: float = 0.0
    error: str | None = None
    workspace: str = ""
    stop_reason: str = ""

    def to_dict(self) -> dict[str, Any]:
        data = asdict(self)
        data["failure_class"] = str(self.failure_class) if self.failure_class else ""
        return data


@dataclass(slots=True)
class CaseReport:
    case_id: str
    tags: list[str]
    mode: str
    num_trials: int
    success_rate: float
    passed: bool
    failure_class: FailureClass
    avg_duration: float
    reasons: list[str] = field(default_factory=list)
    trials: list[TrialResult] = field(default_factory=list)
    failure_hint: str = ""

    def to_dict(self) -> dict[str, Any]:
        return {
            "case_id": self.case_id,
            "tags": list(self.tags),
            "mode": self.mode,
            "num_trials": self.num_trials,
            "success_rate": self.success_rate,
            "passed": self.passed,
            "failure_class": str(self.failure_class) if self.failure_class else "",
            "avg_duration": self.avg_duration,
            "reasons": list(self.reasons),
            "failure_hint": self.failure_hint,
            "trials": [t.to_dict() for t in self.trials],
        }


@dataclass(slots=True)
class HarnessReport:
    run_id: str
    profile: str
    passed: int
    failed: int
    total: int
    cases: list[CaseReport] = field(default_factory=list)
    artifacts_dir: str = ""

    @property
    def ok(self) -> bool:
        return self.failed == 0

    def to_dict(self) -> dict[str, Any]:
        return {
            "run_id": self.run_id,
            "profile": self.profile,
            "passed": self.passed,
            "failed": self.failed,
            "total": self.total,
            "ok": self.ok,
            "artifacts_dir": self.artifacts_dir,
            "cases": [c.to_dict() for c in self.cases],
        }
