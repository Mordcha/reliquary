"""Decks the add-on is willing to watch.

The default list is exactly Reliquary::_smoke. Any other deck, including a
missing or unreadable list, leaves the add-on inert.
"""

from __future__ import annotations

import json
from pathlib import Path

DEFAULT_DECKS = ("Reliquary::_smoke",)


class Allowlist:
    def __init__(self, path: Path) -> None:
        self.path = Path(path)
        self._decks: tuple[str, ...] = ()
        self.load()

    @property
    def decks(self) -> tuple[str, ...]:
        return self._decks

    def allows(self, deck_name: str | None) -> bool:
        if not isinstance(deck_name, str) or not deck_name:
            return False
        return deck_name in self._decks

    def load(self) -> tuple[str, ...]:
        if not self.path.is_file():
            self._decks = DEFAULT_DECKS
            self._write(self._decks)
            return self._decks
        try:
            document = json.loads(self.path.read_text(encoding="utf-8"))
            raw = document["decks"]
            if not isinstance(raw, list) or not all(isinstance(item, str) for item in raw):
                raise ValueError("decks must be a list of strings")
        except (OSError, ValueError, KeyError, TypeError, json.JSONDecodeError):
            self._decks = ()
            return self._decks
        self._decks = tuple(raw)
        return self._decks

    def replace(self, decks: list[str]) -> tuple[str, ...]:
        if not isinstance(decks, list) or not all(isinstance(item, str) and item for item in decks):
            raise ValueError("decks must be a list of non-empty strings")
        self._decks = tuple(decks)
        self._write(self._decks)
        return self._decks

    def _write(self, decks: tuple[str, ...]) -> None:
        self.path.parent.mkdir(parents=True, exist_ok=True)
        payload = json.dumps({"decks": list(decks)}, indent=2) + "\n"
        temporary = self.path.with_suffix(".json.tmp")
        temporary.write_text(payload, encoding="utf-8")
        temporary.replace(self.path)
