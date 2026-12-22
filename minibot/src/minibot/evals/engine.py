"""Execution Engine: run one trial against minibot AgentRunner."""

from __future__ import annotations

import time
import uuid
from pathlib import Path
from typing import Any

from minibot.agent.runner import AgentRunner
from minibot.agent.tools.builtin import SYSTEM_PROMPT, register_default_tools
from minibot.evals.environment import open_trial_environment
from minibot.evals.graders.base import grade_trial
from minibot.evals.mock_provider import FakeProvider, responses_from_script
from minibot.evals.models import EvalCase, FailureClass, TrialResult
from minibot.providers.base import LLMProvider


async def run_trial(
    case: EvalCase,
    *,
    profile: str,
    trial_index: int = 0,
    live_provider: LLMProvider | None = None,
    live_model: str = "eval-model",
) -> TrialResult:
    trial_id = f"{case.id}__t{trial_index}_{uuid.uuid4().hex[:8]}"
    t0 = time.perf_counter()

    if profile == "mock":
        if not case.script:
            return TrialResult(
                trial_id=trial_id,
                case_id=case.id,
                success=False,
                failure_class=FailureClass.HARNESS,
                error="mock case requires script",
                duration_seconds=time.perf_counter() - t0,
            )
        provider: LLMProvider = FakeProvider(responses=responses_from_script(case.script))
        model = "eval-mock"
    else:
        if live_provider is None:
            return TrialResult(
                trial_id=trial_id,
                case_id=case.id,
                success=False,
                failure_class=FailureClass.HARNESS,
                error="live profile requires a provider",
                duration_seconds=time.perf_counter() - t0,
            )
        provider = live_provider
        model = live_model

    with open_trial_environment() as env:
        tools = register_default_tools()
        runner = AgentRunner(provider)
        try:
            result = await runner.run(
                messages=[{"role": "user", "content": case.prompt}],
                tools=tools,
                model=model,
                max_iterations=case.max_iterations,
                temperature=0.0,
                system=SYSTEM_PROMPT,
            )
        except Exception as exc:  # noqa: BLE001 — trial boundary
            return TrialResult(
                trial_id=trial_id,
                case_id=case.id,
                success=False,
                failure_class=FailureClass.ERROR,
                error=f"{type(exc).__name__}: {exc}",
                duration_seconds=time.perf_counter() - t0,
                workspace=str(env.workspace),
            )

        trial = TrialResult(
            trial_id=trial_id,
            case_id=case.id,
            success=False,  # filled by grader
            content=result.content or "",
            tools_used=list(result.tools_used),
            trace=list(result.trace),
            duration_seconds=time.perf_counter() - t0,
            workspace=str(env.workspace),
            stop_reason=result.stop_reason,
        )
        grade = grade_trial(case, trial, workspace=env.workspace, profile=profile)
        trial.scores = dict(grade.scores)
        trial.reasons = list(grade.reasons)
        if case.expect.expect_fail:
            # Boundary demo: we *want* graders to fail; invert for suite success.
            inverted_ok = not grade.passed
            if case.expect.expected_failure_class:
                inverted_ok = inverted_ok and (
                    str(grade.failure_class) == case.expect.expected_failure_class
                )
            trial.success = inverted_ok
            trial.failure_class = (
                FailureClass.NONE
                if inverted_ok
                else (grade.failure_class or FailureClass.HARNESS)
            )
            if not inverted_ok:
                trial.reasons = [
                    *trial.reasons,
                    "expect_fail: graders should have failed "
                    f"(got passed={grade.passed}, class={grade.failure_class})",
                ]
        else:
            trial.success = grade.passed
            trial.failure_class = grade.failure_class
        return trial


def write_trial_artifact(artifacts_dir: Path, trial: TrialResult) -> Path:
    import json

    case_dir = artifacts_dir / trial.case_id
    case_dir.mkdir(parents=True, exist_ok=True)
    path = case_dir / f"{trial.trial_id}.json"
    path.write_text(json.dumps(trial.to_dict(), ensure_ascii=False, indent=2), encoding="utf-8")
    return path
