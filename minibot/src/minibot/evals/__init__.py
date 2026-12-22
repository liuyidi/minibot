"""Agent evaluation harness (Phase 21).

Architecture mirrors the AgentGuide pattern:

- Task Manager → load YAML cases
- Environment Manager → temp workspace + tool bind
- Agent Interface → minibot ``AgentRunner`` + tools
- Execution Engine → trials (mock / live)
- Grading System → rule + trajectory graders
- Report Generator → JSON + Markdown

Not the heartbeat notification gate in ``minibot.utils.evaluator``.
"""

from __future__ import annotations

from minibot.evals.harness import AgentEvaluationHarness
from minibot.evals.models import EvalCase, FailureClass, TrialResult

__all__ = [
    "AgentEvaluationHarness",
    "EvalCase",
    "FailureClass",
    "TrialResult",
]
