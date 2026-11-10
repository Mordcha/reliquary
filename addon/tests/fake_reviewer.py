"""Fires the reviewer notifications a real Anki session would, without Anki."""

from __future__ import annotations

import json
from dataclasses import dataclass, field

from reliquary_addon.host import MESSAGE_PREFIX


@dataclass
class FakeCard:
    deck_name: str = "Reliquary::_smoke"
    answer_buttons: tuple[int, ...] = (1, 2, 3, 4)
    leech: bool = False
    type_in: bool = False
    template: str = ""
    type_in_expected: str | None = None
    question_html: str = ""
    due_remaining: int | None = 12
    seed: int = 1
    clock: str = "2026-11-09T00:00:00.000Z"
    pool: list = field(default_factory=list)
    chamber_size: int | None = None
    cached_overdue: int | None = None
    vault_length: int | None = None


class WebContent:
    def __init__(self) -> None:
        self.body = "<div id='qa'>card</div>"
        self.head = ""
        self.css: list[str] = []
        self.js: list[str] = []


class _Hook:
    def __init__(self, name: str, filtering: bool = False) -> None:
        self.name = name
        self.filtering = filtering
        self.fns: list = []

    def append(self, fn) -> None:
        self.fns.append(fn)

    def __call__(self, *args):
        if not self.filtering:
            for fn in self.fns:
                fn(*args)
            return None
        value = args[0]
        rest = args[1:]
        for fn in self.fns:
            value = fn(value, *rest)
        return value


class FakeGuiHooks:
    FILTERS = frozenset({"webview_did_receive_js_message"})
    NAMES = (
        "reviewer_did_show_question",
        "reviewer_did_show_answer",
        "reviewer_did_answer_card",
        "state_did_undo",
        "webview_will_set_content",
        "webview_did_receive_js_message",
        "reviewer_will_end",
        "day_did_change",
    )

    def __init__(self) -> None:
        for name in self.NAMES:
            setattr(self, name, _Hook(name, name in self.FILTERS))

    def registered(self) -> dict[str, int]:
        return {name: len(getattr(self, name).fns) for name in self.NAMES}


class FakeReviewer:
    """Show question, reveal, rate, undo, plus pause, timeout, and end."""

    reliquary_reviewer = True

    def __init__(self, host, card: FakeCard, hooks: FakeGuiHooks | None = None) -> None:
        self.host = host
        self.card = card
        self.hooks = hooks
        self.web_content = WebContent()

    def show_question(self) -> None:
        if self.hooks:
            self.hooks.webview_will_set_content(self.web_content, self)
            self.hooks.reviewer_did_show_question(self.card)
            return
        self.host.on_webview_will_set_content(self.web_content, self)
        self.host.on_show_question(self.card)

    def show_answer(self) -> None:
        if self.hooks:
            self.hooks.reviewer_did_show_answer(self.card)
            return
        self.host.on_show_answer(self.card)

    def rate(self, ease: int) -> None:
        if self.hooks:
            self.hooks.reviewer_did_answer_card(self, self.card, ease)
            return
        self.host.on_rated(self, self.card, ease)

    def undo(self) -> None:
        if self.hooks:
            self.hooks.state_did_undo(object())
            return
        self.host.on_undo(object())

    def pause(self) -> None:
        self.host.on_pause()

    def resume(self) -> None:
        self.host.on_resume()

    def timeout(self) -> None:
        self.host.on_timeout()

    def end(self) -> None:
        if self.hooks:
            self.hooks.reviewer_will_end()
            return
        self.host.on_reviewer_will_end()

    def day_change(self) -> None:
        if self.hooks:
            self.hooks.day_did_change()
            return
        self.host.on_day_change()

    def js(self, payload: dict):
        message = MESSAGE_PREFIX + json.dumps(payload)
        if self.hooks:
            return self.hooks.webview_did_receive_js_message((False, None), message, self)
        return self.host.on_js_message((False, None), message, self)
