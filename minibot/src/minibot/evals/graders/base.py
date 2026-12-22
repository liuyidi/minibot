"""Grader ABC + composite grading pipeline."""

from __future__ import annotations

from abc import ABC, abstractmethod
from pathlib import Path

from minibot.evals.models import EvalCase, FailureClass, GradeResult, TrialResult


class BaseGrader(ABC):
    @property
    @abstractmethod
    def name(self) -> str:
        raise NotImplementedError

    @abstractmethod
    def grade(
        self,
        case: EvalCase,
        trial: TrialResult,
        *,
        workspace: Path,
        profile: str,
    ) -> GradeResult:
        raise NotImplementedError


def grade_trial(
    case: EvalCase,
    trial: TrialResult,
    *,
    workspace: Path,
    profile: str,
    graders: list[BaseGrader] | None = None,
) -> GradeResult:
    """Run graders in order; short-circuit on first hard fail."""
    pipeline = graders or _default_graders()
    scores: dict[str, float] = {}
    reasons: list[str] = []

    if trial.error:
        return GradeResult(
            passed=False,
            scores={"error": 0.0},
            reasons=[trial.error],
            failure_class=FailureClass.ERROR,
            grader="pipeline",
        )

    for grader in pipeline:
        result = grader.grade(case, trial, workspace=workspace, profile=profile)
        scores.update(result.scores)
        reasons.extend(result.reasons)
        if not result.passed:
            return GradeResult(
                passed=False,
                scores=scores,
                reasons=reasons,
                failure_class=result.failure_class or FailureClass.ASSERTION,
                grader=grader.name,
            )

    return GradeResult(
        passed=True,
        scores=scores,
        reasons=reasons,
        failure_class=FailureClass.NONE,
        grader="pipeline",
    )


def _default_graders() -> list[BaseGrader]:
    from minibot.evals.graders.rule import RuleGrader
    from minibot.evals.graders.trajectory import TrajectoryGrader

    return [RuleGrader(), TrajectoryGrader()]
