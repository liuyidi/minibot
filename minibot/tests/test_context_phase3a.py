"""Phase 3a: context assembly + compaction."""

from __future__ import annotations

import asyncio
from pathlib import Path

from fake_provider import FakeProvider, text_response

from minibot.agent.context import build_system_prompt, inspect_context
from minibot.agent.loop import AgentLoop
from minibot.agent.runner import AgentRunner
from minibot.agent.tools.builtin import SYSTEM_PROMPT, register_default_tools
from minibot.agent.tools.spawn import attach_spawn_tool
from minibot.config.app_config import AppConfig
from minibot.session.store import SessionStore


def test_soul_md_in_system_prompt(tmp_path: Path) -> None:
    (tmp_path / "SOUL.md").write_text("Be terse and prefer diffs.\n", encoding="utf-8")
    built = build_system_prompt(workspace=tmp_path, identity=SYSTEM_PROMPT)
    assert "Be terse and prefer diffs" in built.text
    assert built.flags["soul"] is True
    assert built.flags["user"] is False


def test_inspect_context_marks_missing_bootstrap(tmp_path: Path) -> None:
    info = inspect_context(workspace=tmp_path, identity=SYSTEM_PROMPT)
    assert info["flags"]["soul"] is False
    assert "SOUL.md" in info["missing_bootstrap"]


def _make_loop(
    tmp_path: Path,
    provider: FakeProvider,
    *,
    compact_threshold: int = 8,
    compact_keep_recent: int = 4,
    compact_max_tokens: int = 1024,
) -> tuple[AgentLoop, SessionStore]:
    sessions = SessionStore(data_dir=tmp_path / "data")
    tools = register_default_tools()
    runner = AgentRunner(provider)
    config = AppConfig(
        model="fake-model",
        max_iterations=4,
        temperature=0.0,
        compact_threshold=compact_threshold,
        compact_keep_recent=compact_keep_recent,
        compact_max_tokens=compact_max_tokens,
    )
    loop = AgentLoop(
        sessions=sessions,
        tools=tools,
        runner=runner,
        config=config,
        system_prompt=SYSTEM_PROMPT,
    )
    attach_spawn_tool(tools, loop=loop)
    return loop, sessions


def test_compaction_summarizes_and_keeps_recent(tmp_path: Path) -> None:
    # Drain after each turn so FakeProvider's scripted replies stay ordered
    # (background compact and the next turn share the session lock).
    provider = FakeProvider(
        responses=[
            text_response("ok-0"),
            text_response("ok-1"),
            text_response("ok-2"),
            text_response("SUMMARY: user talked about cats and dogs"),
            text_response("ok-4"),
            text_response("ok-5"),
            text_response("SUMMARY2: later"),
        ]
    )

    async def _run() -> None:
        loop, sessions = _make_loop(
            tmp_path,
            provider,
            compact_threshold=6,
            compact_keep_recent=2,
        )
        session = sessions.create(workspace=tmp_path)
        for i in range(5):
            await loop.handle_turn(session.id, f"msg-{i}")
            await loop.drain_compactions()
        fresh = sessions.get(session.id)
        assert fresh is not None
        assert len(fresh.messages) <= 4
        assert "cats" in (fresh.summary or "").lower() or "SUMMARY" in (fresh.summary or "")
        assert loop.compaction_log
        assert any(e.get("ok") for e in loop.compaction_log)

    asyncio.run(_run())


def test_compaction_passes_max_tokens(tmp_path: Path) -> None:
    provider = FakeProvider(responses=[text_response("SUMMARY: short")])

    async def _run() -> None:
        loop, sessions = _make_loop(
            tmp_path,
            provider,
            compact_threshold=1000,
            compact_keep_recent=2,
            compact_max_tokens=768,
        )
        session = sessions.create(workspace=tmp_path)
        sessions.append_messages(
            session.id,
            [
                {"role": "user", "content": "a"},
                {"role": "assistant", "content": "1"},
                {"role": "user", "content": "b"},
                {"role": "assistant", "content": "2"},
                {"role": "user", "content": "c"},
                {"role": "assistant", "content": "3"},
            ],
        )
        event = await loop.compact_if_needed(session.id, force=True)
        assert event is not None and event["ok"] is True
        assert provider.calls
        assert provider.calls[0]["max_tokens"] == 768

    asyncio.run(_run())


def test_auto_compaction_does_not_block_turn(tmp_path: Path) -> None:
    """Turn returns before a slow summarizer finishes."""
    release = asyncio.Event()

    class GatedProvider(FakeProvider):
        async def chat(self, messages, *, tools=None, model, temperature=None, max_tokens=None):  # noqa: ANN001
            is_compact = any(
                isinstance(m.get("content"), str) and "archival summary" in m["content"]
                for m in messages
                if m.get("role") == "system"
            )
            if is_compact:
                await release.wait()
            return await super().chat(
                messages,
                tools=tools,
                model=model,
                temperature=temperature,
                max_tokens=max_tokens,
            )

    provider = GatedProvider(
        responses=[
            text_response("ok-0"),
            text_response("ok-1"),
            text_response("ok-2"),
            text_response("SUMMARY: gated"),
        ]
    )

    async def _run() -> None:
        loop, sessions = _make_loop(
            tmp_path,
            provider,
            compact_threshold=6,
            compact_keep_recent=2,
        )
        session = sessions.create(workspace=tmp_path)
        await loop.handle_turn(session.id, "msg-0")
        await loop.drain_compactions()
        await loop.handle_turn(session.id, "msg-1")
        await loop.drain_compactions()
        # Next turn crosses the threshold and schedules gated background compact.
        result = await loop.handle_turn(session.id, "msg-2")
        assert result.content == "ok-2"
        mid = sessions.get(session.id)
        assert mid is not None
        assert len(mid.messages) > 6
        assert not mid.summary
        assert loop._compact_tasks  # noqa: SLF001 — pending background work
        release.set()
        await loop.drain_compactions()
        fresh = sessions.get(session.id)
        assert fresh is not None
        assert len(fresh.messages) == 2
        assert "SUMMARY" in (fresh.summary or "") or "gated" in (fresh.summary or "").lower()

    asyncio.run(_run())


def test_handle_turn_uses_workspace_soul(tmp_path: Path) -> None:
    (tmp_path / "SOUL.md").write_text("Always mention BANANA.\n", encoding="utf-8")
    provider = FakeProvider(responses=[text_response("hi")])

    async def _run() -> None:
        loop, sessions = _make_loop(tmp_path, provider, compact_threshold=1000)
        session = sessions.create(workspace=tmp_path)
        await loop.handle_turn(session.id, "hello")
        await loop.drain_compactions()
        # First provider call messages should include system with BANANA
        assert provider.calls
        sys_msg = provider.calls[0]["messages"][0]
        assert sys_msg["role"] == "system"
        assert "BANANA" in sys_msg["content"]

    asyncio.run(_run())
