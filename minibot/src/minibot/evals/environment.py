"""Environment Manager: per-trial workspace bind + cleanup."""

from __future__ import annotations

from contextlib import contextmanager
from dataclasses import dataclass
from pathlib import Path
from tempfile import TemporaryDirectory
from typing import Iterator

from minibot.security.workspace_access import WorkspaceBind, bind_workspace, reset_workspace


@dataclass(slots=True)
class TrialEnvironment:
    workspace: Path
    _tmpdir: TemporaryDirectory[str]
    _bind: WorkspaceBind

    def close(self) -> None:
        reset_workspace(self._bind)
        self._tmpdir.cleanup()


@contextmanager
def open_trial_environment(*, access_mode: str = "restricted") -> Iterator[TrialEnvironment]:
    tmp = TemporaryDirectory(prefix="minibot-eval-")
    workspace = Path(tmp.name).resolve()
    bind = bind_workspace(workspace, access_mode=access_mode)
    env = TrialEnvironment(workspace=workspace, _tmpdir=tmp, _bind=bind)
    try:
        yield env
    finally:
        env.close()
