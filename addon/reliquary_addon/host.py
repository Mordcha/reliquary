"""Turn reviewer notifications into HUD commands.

Game numbers stay in ReliquaryRules, which the HUD loads. This object decides
whether the current deck is allowed, then tells the HUD which API call to make.
"""

from __future__ import annotations

import json
from pathlib import Path

from reliquary_addon.allowlist import Allowlist
from reliquary_addon.inject import inject_bottom, inject_reviewer
from reliquary_addon.observe import (
    answer_eases,
    card_from_context,
    deck_name,
    due_remaining,
    is_bottom_bar,
    is_leech,
    is_reviewer,
    type_in_token,
)
from reliquary_addon.store import Store, StoreError

MESSAGE_PREFIX = "reliquary:"
VALID_EASES = (1, 2, 3, 4)


class RecordingBridge:
    def __init__(self) -> None:
        self.commands: list[dict] = []

    def send(self, command: dict, echo: bool = True) -> None:
        del echo
        self.commands.append(command)


class Host:
    def __init__(
        self,
        user_files: Path,
        bridge: object | None = None,
        package_id: str = "reliquary",
    ) -> None:
        self.user_files = Path(user_files)
        self.user_files.mkdir(parents=True, exist_ok=True)
        self.allowlist = Allowlist(self.user_files / "allowlist.json")
        self.store = Store(self.user_files / "reliquary.json")
        self.bridge = bridge if bridge is not None else RecordingBridge()
        self.package_id = package_id
        self.active = False
        self.deck: str | None = None
        self.day_changes = 0
        self.injections = 0

    @property
    def commands(self) -> list[dict]:
        return self.bridge.commands

    def on_show_question(self, card: object) -> None:
        if not self._allows(card):
            self._sleep()
            return
        self.active = True
        self.deck = deck_name(card)
        command: dict = {
            "op": "question",
            "deck": self.deck,
            "eases": answer_eases(card),
            "leech": is_leech(card),
            "typeIn": type_in_token(card),
            "due": due_remaining(card),
            "load": self.store.read_text(),
            "seed": _optional_int(getattr(card, "seed", None)) or 1,
            "clock": _clock(card),
            "pool": list(getattr(card, "pool", []) or []),
            "allowlist": list(self.allowlist.decks),
        }
        chamber = _optional_int(getattr(card, "chamber_size", None))
        if chamber is not None:
            command["chamberSize"] = chamber
        overdue = _optional_int(getattr(card, "cached_overdue", None))
        if overdue is not None:
            command["cachedOverdue"] = overdue
        vault = _optional_int(getattr(card, "vault_length", None))
        if vault is not None:
            command["vaultLength"] = vault
        self._emit(command)

    def on_show_answer(self, card: object) -> None:
        if not self._allows(card):
            self._sleep()
            return
        self.active = True
        self._emit({"op": "answer"})

    def on_rated(self, reviewer: object, card: object, ease: int) -> None:
        if not self._allows(card):
            self._sleep()
            return
        if isinstance(ease, bool) or not isinstance(ease, int) or ease not in VALID_EASES:
            return
        self.active = True
        self._emit({"op": "rate", "ease": ease})

    def on_undo(self, changes: object = None) -> None:
        if not self.active:
            return
        self._emit({"op": "undo"})

    def on_pause(self, echo: bool = True) -> None:
        if not self.active:
            return
        self._emit({"op": "pause"}, echo=echo)

    def on_resume(self, echo: bool = True) -> None:
        if not self.active:
            return
        self._emit({"op": "resume"}, echo=echo)

    def on_timeout(self, echo: bool = True) -> None:
        if not self.active:
            return
        self._emit({"op": "timeout"}, echo=echo)

    def on_reviewer_will_end(self) -> None:
        if not self.active:
            return
        self._emit({"op": "end"})
        self.active = False
        self.deck = None

    def on_day_change(self) -> None:
        if not self.active:
            return
        self.day_changes += 1
        self._emit({"op": "day"})

    def on_webview_will_set_content(self, web_content: object, context: object) -> None:
        card = card_from_context(context)
        if is_bottom_bar(context):
            if self._allows(card):
                inject_bottom(web_content)
            return
        if is_reviewer(context) and self._allows(card):
            inject_reviewer(web_content, self.package_id)
            self.injections += 1

    def on_js_message(self, handled: object, message: object, context: object):
        if isinstance(handled, tuple) and handled and handled[0]:
            return handled
        payload = parse_payload(message)
        if payload is None:
            if isinstance(handled, tuple):
                return handled
            return (False, None)
        return self._handle_payload(payload)

    def _handle_payload(self, payload: dict) -> tuple[bool, dict]:
        kind = payload.get("type")
        if kind == "ready":
            return (True, {"ok": True})
        if not self.active:
            return (True, {"ok": False, "error": "inert"})
        if kind == "save":
            return self._save(payload.get("json"))
        if kind == "pause":
            self.on_pause(echo=False)
            return (True, {"ok": True})
        if kind == "resume":
            self.on_resume(echo=False)
            return (True, {"ok": True})
        if kind == "timeout":
            self.on_timeout(echo=False)
            return (True, {"ok": True})
        if kind == "buttons":
            eases = _clean_ease_list(payload.get("eases"))
            if not eases:
                return (True, {"ok": False, "error": "no buttons"})
            self._emit({"op": "buttons", "eases": eases})
            return (True, {"ok": True})
        if kind == "due":
            remaining = payload.get("remaining")
            if isinstance(remaining, bool) or not isinstance(remaining, int):
                return (True, {"ok": False, "error": "due"})
            self._emit({"op": "due", "remaining": remaining})
            return (True, {"ok": True})
        return (True, {"ok": False, "error": "unknown"})

    def _save(self, encoded: object) -> tuple[bool, dict]:
        if not isinstance(encoded, str):
            return (True, {"ok": False, "error": "save"})
        try:
            document = json.loads(encoded)
            self.store.write_document(document, self.allowlist.allows)
        except (StoreError, json.JSONDecodeError, TypeError, ValueError) as exc:
            return (True, {"ok": False, "error": str(exc)})
        return (True, {"ok": True})

    def _allows(self, card: object) -> bool:
        return self.allowlist.allows(deck_name(card))

    def _sleep(self) -> None:
        was_active = self.active
        self.active = False
        self.deck = None
        if was_active:
            self._emit({"op": "sleep"})

    def _emit(self, command: dict, echo: bool = True) -> None:
        self.bridge.send(command, echo=echo)


def parse_payload(message: object) -> dict | None:
    if not isinstance(message, str) or not message.startswith(MESSAGE_PREFIX):
        return None
    try:
        payload = json.loads(message[len(MESSAGE_PREFIX) :])
    except json.JSONDecodeError:
        return None
    if not isinstance(payload, dict) or not isinstance(payload.get("type"), str):
        return None
    return payload


def _optional_int(value: object) -> int | None:
    if isinstance(value, bool) or not isinstance(value, int):
        return None
    return value


def _clock(card: object) -> str:
    clock = getattr(card, "clock", None)
    if isinstance(clock, str) and clock:
        return clock
    return "2026-11-09T00:00:00.000Z"


def _clean_ease_list(raw: object) -> list[int]:
    if not isinstance(raw, list):
        return []
    eases: list[int] = []
    for item in raw:
        if isinstance(item, bool) or not isinstance(item, int):
            continue
        if item in VALID_EASES and item not in eases:
            eases.append(item)
    return eases
