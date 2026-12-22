"""CLI: ``python -m minibot.evals run``."""

from __future__ import annotations

import argparse
import asyncio
import sys


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="minibot.evals", description="minibot agent eval harness")
    sub = parser.add_subparsers(dest="command", required=True)

    run = sub.add_parser("run", help="Run eval cases")
    run.add_argument("--cases", default=None, help="Cases directory (default: minibot/evals/cases)")
    run.add_argument("--artifacts", default=None, help="Artifacts root (default: minibot/evals/artifacts)")
    run.add_argument("--profile", choices=("mock", "live"), default="mock")
    run.add_argument("--case", default=None, help="Run a single case id")
    run.add_argument("--tags", default=None, help="Comma-separated tag filter")
    run.add_argument("--model", default="eval-model", help="Live profile model id")
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if args.command != "run":
        parser.print_help()
        return 2
    return asyncio.run(_run(args))


async def _run(args: argparse.Namespace) -> int:
    from minibot.evals.harness import AgentEvaluationHarness

    live_provider = None
    if args.profile == "live":
        live_provider = _build_live_provider()
        if live_provider is None:
            print("live profile requires OPENAI_API_KEY / configured provider", file=sys.stderr)
            return 2

    tags = [t.strip() for t in (args.tags or "").split(",") if t.strip()] or None
    harness = AgentEvaluationHarness(
        cases_dir=args.cases,
        artifacts_root=args.artifacts,
        profile=args.profile,
        live_provider=live_provider,
        live_model=args.model,
    )
    report = await harness.run(case_id=args.case, tags=tags)
    print(
        f"evals {report.run_id}: {report.passed}/{report.total} passed "
        f"(failed={report.failed}) profile={report.profile}"
    )
    print(f"artifacts: {report.artifacts_dir}")
    for case in report.cases:
        mark = "PASS" if case.passed else "FAIL"
        fc = f" [{case.failure_class}]" if case.failure_class else ""
        print(f"  {mark} {case.case_id}{fc}")
        if not case.passed:
            for reason in case.reasons[:5]:
                print(f"    - {reason}")
    return 0 if report.ok else 1


def _build_live_provider():
    """Best-effort OpenAI-compat provider from env/settings."""
    try:
        from minibot.config.settings import get_settings
        from minibot.providers.openai_compat import OpenAICompatProvider

        settings = get_settings()
        api_key = (getattr(settings, "openai_api_key", None) or "").strip()
        if not api_key:
            import os

            api_key = (os.environ.get("OPENAI_API_KEY") or "").strip()
        if not api_key:
            return None
        base_url = getattr(settings, "openai_base_url", None) or "https://api.openai.com/v1"
        return OpenAICompatProvider(api_key=api_key, base_url=base_url)
    except Exception:  # noqa: BLE001
        return None
