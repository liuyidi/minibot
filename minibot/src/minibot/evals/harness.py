"""Agent Evaluation Harness — Task → Trial → Grade → Report."""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from pathlib import Path

from minibot.evals.engine import run_trial, write_trial_artifact
from minibot.evals.models import EvalCase, FailureClass, HarnessReport, TrialResult
from minibot.evals.report import case_report_from_trials, write_reports
from minibot.evals.task_loader import default_cases_dir, load_cases
from minibot.providers.base import LLMProvider


def default_artifacts_root() -> Path:
    return Path(__file__).resolve().parents[3] / "evals" / "artifacts"


class AgentEvaluationHarness:
    """Coordinates Task Manager → Environment → Agent → Engine → Graders → Report."""

    def __init__(
        self,
        *,
        cases_dir: str | Path | None = None,
        artifacts_root: str | Path | None = None,
        profile: str = "mock",
        live_provider: LLMProvider | None = None,
        live_model: str = "eval-model",
    ) -> None:
        self.cases_dir = Path(cases_dir) if cases_dir else default_cases_dir()
        self.artifacts_root = Path(artifacts_root) if artifacts_root else default_artifacts_root()
        self.profile = profile
        self.live_provider = live_provider
        self.live_model = live_model

    async def run(
        self,
        *,
        case_id: str | None = None,
        tags: list[str] | None = None,
    ) -> HarnessReport:
        cases = load_cases(
            self.cases_dir,
            case_id=case_id,
            tags=tags,
            profile=self.profile,
        )
        run_id = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ") + "_" + uuid.uuid4().hex[:6]
        artifacts_dir = self.artifacts_root / run_id
        artifacts_dir.mkdir(parents=True, exist_ok=True)

        case_reports = []
        for case in cases:
            trials = await self._run_case(case, artifacts_dir=artifacts_dir)
            # Nondeterminism check: mock cases with trials>=2 must all match success.
            if self.profile == "mock" and len(trials) >= 2:
                successes = {t.success for t in trials}
                if len(successes) > 1:
                    for t in trials:
                        t.success = False
                        t.failure_class = FailureClass.NONDETERMINISM
                        t.reasons = [*t.reasons, "mock trials disagree (nondeterminism)"]
            report = case_report_from_trials(
                case.id, case.tags, case.mode, case.failure_hint, trials
            )
            case_reports.append(report)

        passed = sum(1 for c in case_reports if c.passed)
        failed = len(case_reports) - passed
        harness_report = HarnessReport(
            run_id=run_id,
            profile=self.profile,
            passed=passed,
            failed=failed,
            total=len(case_reports),
            cases=case_reports,
            artifacts_dir=str(artifacts_dir),
        )
        write_reports(harness_report, artifacts_dir)
        return harness_report

    async def _run_case(self, case: EvalCase, *, artifacts_dir: Path) -> list[TrialResult]:
        n = case.trials if self.profile == "mock" else max(1, case.trials)
        # Default mock nondeterminism probe: happy cases run twice unless overridden.
        if self.profile == "mock" and case.trials == 1 and "nondeterminism" in case.tags:
            n = 2
        trials: list[TrialResult] = []
        for i in range(n):
            trial = await run_trial(
                case,
                profile=self.profile,
                trial_index=i,
                live_provider=self.live_provider,
                live_model=self.live_model,
            )
            write_trial_artifact(artifacts_dir, trial)
            trials.append(trial)
        return trials
