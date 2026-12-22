"""Scriptable LLM provider for mock evals (same contract as tests/fake_provider)."""

from __future__ import annotations

from collections.abc import AsyncIterator
from dataclasses import dataclass, field
from typing import Any

from minibot.evals.models import ScriptStep
from minibot.providers.base import (
    LLMProvider,
    LLMResponse,
    ReasoningDelta,
    StreamEnd,
    StreamEvent,
    TextDelta,
    ToolCallRequest,
    UsageEnd,
)


@dataclass
class FakeProvider(LLMProvider):
    """Pop ``LLMResponse`` scripts in order; record every call."""

    responses: list[LLMResponse] = field(default_factory=list)
    calls: list[dict[str, Any]] = field(default_factory=list)
    exhausted_error: str = "unexpected extra LLM call"

    def __post_init__(self) -> None:
        self.responses = list(self.responses)

    async def chat(
        self,
        messages: list[dict[str, Any]],
        *,
        tools: list[dict[str, Any]] | None = None,
        model: str,
        temperature: float | None = None,
        max_tokens: int | None = None,
    ) -> LLMResponse:
        self.calls.append(
            {
                "messages": messages,
                "tools": tools,
                "model": model,
                "temperature": temperature,
                "max_tokens": max_tokens,
            }
        )
        if not self.responses:
            return LLMResponse(content=self.exhausted_error, finish_reason="error")
        return self.responses.pop(0)

    async def chat_stream(
        self,
        messages: list[dict[str, Any]],
        *,
        tools: list[dict[str, Any]] | None = None,
        model: str,
        temperature: float | None = None,
        max_tokens: int | None = None,
    ) -> AsyncIterator[StreamEvent]:
        response = await self.chat(
            messages,
            tools=tools,
            model=model,
            temperature=temperature,
            max_tokens=max_tokens,
        )
        if response.reasoning:
            yield ReasoningDelta(text=response.reasoning)
        if response.content:
            yield TextDelta(text=response.content)
        if response.usage:
            yield UsageEnd(usage=response.usage)
        yield StreamEnd(
            finish_reason=response.finish_reason,
            content=response.content,
            tool_calls=list(response.tool_calls),
            reasoning=response.reasoning,
            usage=response.usage,
        )


def text_response(content: str, *, finish_reason: str = "stop") -> LLMResponse:
    return LLMResponse(content=content, finish_reason=finish_reason)


def tool_response(
    name: str,
    arguments: dict[str, Any],
    *,
    call_id: str = "call_1",
    content: str | None = None,
) -> LLMResponse:
    return LLMResponse(
        content=content,
        tool_calls=[ToolCallRequest(id=call_id, name=name, arguments=arguments)],
        finish_reason="tool_calls",
    )


def responses_from_script(script: list[ScriptStep]) -> list[LLMResponse]:
    """Compile YAML script steps into FakeProvider responses."""
    out: list[LLMResponse] = []
    call_i = 0
    for step in script:
        if step.type == "tool_call":
            call_i += 1
            cid = step.call_id or f"call_{call_i}"
            out.append(tool_response(step.name, dict(step.arguments), call_id=cid))
        elif step.type == "message":
            out.append(text_response(step.content))
        else:
            raise ValueError(f"unknown script step type: {step.type!r}")
    if not out or out[-1].finish_reason == "tool_calls":
        # Ensure the loop can terminate if the case omitted a final message.
        out.append(text_response("(eval script end)"))
    return out
