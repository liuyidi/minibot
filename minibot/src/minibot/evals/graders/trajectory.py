"""Trajectory grader: assert on AgentRunner trace shape."""

from __future__ import annotations

from pathlib import Path

from minibot.evals.models import EvalCase, FailureClass, GradeResult, TrialResult


class TrajectoryGrader:
    @property
    def name(self) -> str:
        return "trajectory"

    def grade(
        self,
        case: EvalCase,
        trial: TrialResult,
        *,
        workspace: Path,
        profile: str,
    ) -> GradeResult:
        del workspace, profile  # unused; contract matches BaseGrader
        reasons: list[str] = []
        types = [str(s.get("type") or "") for s in trial.trace]

        if not types:
            reasons.append("empty trace")
        elif "done" not in types and "approval_required" not in types:
            # paused_for_approval also emits approval_required before return
            if trial.stop_reason not in {"paused_for_approval", "aborted", "error"}:
                reasons.append(f"trace missing terminal step; types={types}")

        for needed in case.expect.trace_types_contains:
            if needed not in types:
                reasons.append(f"trace missing type: {needed}")

        # If the case expects tools, require llm_tool_calls + tool_result.
        if case.expect.tools or case.expect.tools_used:
            if "llm_tool_calls" not in types:
                reasons.append("expected llm_tool_calls in trace")
            if "tool_result" not in types:
                reasons.append("expected tool_result in trace")

        passed = not reasons
        return GradeResult(
            passed=passed,
            scores={self.name: 1.0 if passed else 0.0},
            reasons=reasons,
            failure_class=FailureClass.TRAJECTORY if not passed else FailureClass.NONE,
            grader=self.name,
        )
