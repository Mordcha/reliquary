"""Anki entry point. Headless tests import reliquary_addon and never reach this file."""

from __future__ import annotations


def _boot() -> None:
    try:
        import aqt  # noqa: F401
    except Exception:
        return
    from reliquary_addon.live import boot

    boot()


_boot()
