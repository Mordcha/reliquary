"""Per-add-on files Anki keeps across updates."""

from __future__ import annotations

from pathlib import Path


def addon_root() -> Path:
    return Path(__file__).resolve().parents[1]


def user_files_dir() -> Path:
    path = addon_root() / "user_files"
    path.mkdir(parents=True, exist_ok=True)
    return path
