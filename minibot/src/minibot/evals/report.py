"""Report Generator: JSON + Markdown summaries."""

from __future__ import annotations

import json
from pathlib import Path

from minibot.evals.models import CaseReport, HarnessReport


def write_reports(report: HarnessReport, artifacts_dir: Path) -> tuple[Path, Path]:
    artifacts_dir.mkdir(parents=True, exist_ok=True)
    summary_path = artifacts_dir / "summary.json"
    md_path = artifacts_dir / "report.md"
    summary_path.write_text(
        json.dumps(report.to_dict(), ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    md_path.write_text(render_markdown(report), encoding="utf-8")
    # Latest pointer for Dev UI
    latest = artifacts_dir.parent / "latest"
    try:
        if latest.is_symlink() or latest.exists():
            latest.unlink()
        latest.symlink_to(artifacts_dir.name, target_is_directory=True)
    except OSError:
        # Windows / restricted FS: write a pointer file instead.
        (artifacts_dir.parent / "latest_run_id.txt").write_text(report.run_id + "\n", encoding="utf-8")
    return summary_path, md_path


def render_markdown(report: HarnessReport) -> str:
    lines = [
        f"# minibot evals — `{report.run_id}`",
        "",
        f"- profile: **{report.profile}**",
        f"- passed: **{report.passed}** / {report.total}",
        f"- failed: **{report.failed}**",
        f"- ok: **{report.ok}**",
        "",
        "| case | mode | trials | success_rate | failure_class |",
        "|------|------|--------|--------------|---------------|",
    ]
    for case in report.cases:
        fc = str(case.failure_class) if case.failure_class else "—"
        mark = "✅" if case.passed else "❌"
        lines.append(
            f"| {mark} `{case.case_id}` | {case.mode} | {case.num_trials} | "
            f"{case.success_rate:.0%} | {fc} |"
        )
    lines.append("")
    failed = [c for c in report.cases if not c.passed]
    if failed:
        lines.append("## Failures")
        lines.append("")
        for case in failed:
            lines.append(f"### `{case.case_id}`")
            if case.failure_hint:
                lines.append(f"- hint: {case.failure_hint}")
            for reason in case.reasons:
                lines.append(f"- {reason}")
            lines.append("")
    return "\n".join(lines) + "\n"


def case_report_from_trials(case_id: str, tags: list[str], mode: str, hint: str, trials: list) -> CaseReport:
    from minibot.evals.models import FailureClass, TrialResult

    typed: list[TrialResult] = list(trials)
    n = len(typed) or 1
    wins = sum(1 for t in typed if t.success)
    rate = wins / n
    passed = wins == n
    failure = FailureClass.NONE
    reasons: list[str] = []
    if not passed:
        for t in typed:
            if not t.success:
                failure = t.failure_class or FailureClass.ASSERTION
                reasons.extend(t.reasons)
                if t.error:
                    reasons.append(t.error)
                break
    avg = sum(t.duration_seconds for t in typed) / n if typed else 0.0
    return CaseReport(
        case_id=case_id,
        tags=list(tags),
        mode=mode,
        num_trials=n,
        success_rate=rate,
        passed=passed,
        failure_class=failure,
        avg_duration=avg,
        reasons=reasons,
        trials=typed,
        failure_hint=hint,
    )
