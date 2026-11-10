"""Wallet, discovered lore, and settings in the add-on's user_files folder.

The document is the ReliquaryRules save() JSON plus an `addon` object for the
timer switch and the pause key. Those two are not fields on the rules settings
object. Nothing here is written onto a note.
"""

from __future__ import annotations

import json
from pathlib import Path

RULES_SETTING_KEYS = (
    "questionSeconds",
    "answerSeconds",
    "hardcore",
    "lastDeck",
    "reduceMotion",
    "timerPlus2",
    "dailyShieldOwned",
    "dailyShieldCharges",
    "weaponSkinOwned",
    "vaultWingOwned",
    "lastMode",
    "lastVaultLength",
)

DEFAULT_PAUSE_KEY = "Escape"


class StoreError(ValueError):
    pass


class Store:
    def __init__(self, path: Path) -> None:
        self.path = Path(path)

    def read_text(self) -> str | None:
        if not self.path.is_file():
            return None
        return self.path.read_text(encoding="utf-8")

    def write_document(self, document: dict, allowlist_allows) -> dict:
        cleaned = validate_document(document, allowlist_allows)
        self.path.parent.mkdir(parents=True, exist_ok=True)
        payload = json.dumps(cleaned, indent=2) + "\n"
        temporary = self.path.with_suffix(".json.tmp")
        temporary.write_text(payload, encoding="utf-8")
        temporary.replace(self.path)
        return cleaned


def validate_document(document: object, allowlist_allows) -> dict:
    if not isinstance(document, dict):
        raise StoreError("save document must be an object")
    if document.get("version") != 1:
        raise StoreError("save version must be 1")
    if not isinstance(document.get("rulesVersion"), str):
        raise StoreError("rulesVersion must be a string")
    wallet = document.get("walletShards")
    if not _non_bool_int(wallet) or wallet < 0:
        raise StoreError("walletShards must be a non-negative integer")
    lore = document.get("lore")
    if not isinstance(lore, list):
        raise StoreError("lore must be a list")
    settings = document.get("settings")
    if not isinstance(settings, dict):
        raise StoreError("settings must be an object")
    for key in RULES_SETTING_KEYS:
        if key not in settings:
            raise StoreError(f"settings.{key} is required")
    _check_seconds(settings, "questionSeconds")
    _check_seconds(settings, "answerSeconds")
    _check_bool(settings, "hardcore")
    _check_bool(settings, "reduceMotion")
    last_deck = settings.get("lastDeck")
    if not isinstance(last_deck, str) or not last_deck:
        raise StoreError("lastDeck must be a non-empty string")
    if not allowlist_allows(last_deck):
        raise StoreError("lastDeck is not on the allowlist")
    if not isinstance(settings.get("lastMode"), str):
        raise StoreError("lastMode must be a string")
    addon = document.get("addon")
    if addon is None:
        addon = {}
    if not isinstance(addon, dict):
        raise StoreError("addon must be an object")
    timer_enabled = addon.get("timerEnabled", True)
    pause_key = addon.get("pauseKey", DEFAULT_PAUSE_KEY)
    if not isinstance(timer_enabled, bool):
        raise StoreError("timerEnabled must be a boolean")
    if not isinstance(pause_key, str) or not pause_key.strip() or len(pause_key) > 32:
        raise StoreError("pauseKey must be a short non-empty string")
    cleaned = dict(document)
    cleaned["addon"] = {
        "timerEnabled": timer_enabled,
        "pauseKey": pause_key,
    }
    return cleaned


def _non_bool_int(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _check_seconds(settings: dict, key: str) -> None:
    value = settings.get(key)
    if not _non_bool_int(value) or not 1 <= value <= 600:
        raise StoreError(f"{key} must be an integer from 1 to 600")


def _check_bool(settings: dict, key: str) -> None:
    if not isinstance(settings.get(key), bool):
        raise StoreError(f"{key} must be a boolean")
