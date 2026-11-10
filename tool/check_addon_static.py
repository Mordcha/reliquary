#!/usr/bin/env python3
"""Fail when the add-on source contains scheduler, note, search, or AnkiConnect use.

Scans the add-on package that ships. The token list lives here, not in the add-on.
"""

from __future__ import annotations

import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "addon"
ZIP_PATH = ROOT / "dist" / "reliquary.ankiaddon"

PATTERNS = (
    (re.compile(r"findNotes|find_notes"), "collection-wide note search"),
    (re.compile(r"cardsInfo|cards_info"), "collection-wide card info"),
    (re.compile(r"deckNames|deck_names|all_names\s*\(|decks\.all\s*\("), "collection-wide deck list"),
    (re.compile(r"findCards|find_cards"), "collection-wide card search"),
    (re.compile(r"\bgui[A-Z][A-Za-z]+\b"), "AnkiConnect gui call"),
    (re.compile(r"127\.0\.0\.1|:8765\b"), "AnkiConnect endpoint"),
    (re.compile(r"RELIQUARY_ANKI"), "live Anki switch"),
    (re.compile(r"\bsched\b"), "scheduler access"),
    (re.compile(r"answerCard"), "scheduler answer"),
    (re.compile(r"\bbury\b|\bsuspend\b|reschedul", re.IGNORECASE), "bury, suspend, or reschedule"),
    (re.compile(r"update_note|updateNote|add_note|addNote"), "note write"),
    (re.compile(r"\.flush\s*\("), "note flush"),
    (re.compile(r"setTags|addTag|removeTag|add_tag|remove_tag"), "tag write"),
    (re.compile(r"\bCollection\s*\("), "opening a collection"),
    (re.compile(r"\.anki2\b|\.colpkg\b"), "collection file"),
    (re.compile(r"\brequests\b|\burllib\b|http\.client|\bsocket\b"), "network client"),
)

SCAN_SUFFIXES = {".py", ".js", ".html", ".css"}
SKIP_NAMES = {"reliquary_rules.js"}


def scan_text(label: str, text: str) -> list[str]:
    findings: list[str] = []
    for line_number, line in enumerate(text.splitlines(), start=1):
        for pattern, reason in PATTERNS:
            if pattern.search(line):
                findings.append(f"{label}:{line_number}: {reason}")
    return findings


def scan_tree(root: Path) -> list[str]:
    findings: list[str] = []
    if not root.exists():
        return [f"{root}: missing add-on tree"]
    for path in sorted(root.rglob("*")):
        if not path.is_file():
            continue
        if path.name in SKIP_NAMES or path.suffix not in SCAN_SUFFIXES:
            continue
        if "tests" in path.parts or "__pycache__" in path.parts:
            continue
        findings.extend(scan_text(str(path.relative_to(ROOT)), path.read_text(encoding="utf-8")))
    return findings


def scan_zip(path: Path) -> list[str]:
    if not path.is_file():
        return []
    findings: list[str] = []
    with zipfile.ZipFile(path) as package:
        for info in package.infolist():
            name = Path(info.filename)
            if name.name in SKIP_NAMES or name.suffix not in SCAN_SUFFIXES:
                continue
            text = package.read(info).decode("utf-8", errors="replace")
            findings.extend(scan_text(f"{path.name}:{info.filename}", text))
    return findings


def main() -> int:
    findings = scan_tree(ADDON) + scan_zip(ZIP_PATH)
    if findings:
        print("\n".join(findings), file=sys.stderr)
        print(f"static check failed ({len(findings)})", file=sys.stderr)
        return 1
    print("static check ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
