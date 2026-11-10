"""Boot inside Anki. Headless runs import this module and stop at the missing aqt import."""

from __future__ import annotations

import json

from reliquary_addon.host import Host
from reliquary_addon.hooks import install
from reliquary_addon.paths import user_files_dir


class AnkiJsBridge:
    def __init__(self, main_window: object) -> None:
        self.main_window = main_window
        self.commands: list[dict] = []

    def send(self, command: dict, echo: bool = True) -> None:
        self.commands.append(command)
        if not echo:
            return
        reviewer = getattr(self.main_window, "reviewer", None)
        web = getattr(reviewer, "web", None) if reviewer is not None else None
        if web is None:
            return
        encoded = json.dumps(command)
        web.eval(
            "window.reliquaryHud && window.reliquaryHud.applyCommand(%s);" % encoded
        )


def boot() -> Host | None:
    try:
        from aqt import gui_hooks, mw
    except Exception:
        return None
    package_id = "reliquary"
    manager = getattr(mw, "addonManager", None)
    from_module = getattr(manager, "addonFromModule", None) if manager is not None else None
    if callable(from_module):
        found = from_module(__name__)
        if isinstance(found, str) and found:
            package_id = found
    host = Host(
        user_files=user_files_dir(),
        bridge=AnkiJsBridge(mw),
        package_id=package_id,
    )
    install(gui_hooks, host)
    return host
