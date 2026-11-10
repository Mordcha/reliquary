"""Static ban and the installable package layout."""

from __future__ import annotations

import zipfile
from pathlib import Path

from tool import check_addon_static
from tool.build_addon import OUT, build

ROOT = Path(__file__).resolve().parents[2]


def test_static_check_accepts_the_add_on_and_rejects_a_search():
    assert check_addon_static.scan_tree(ROOT / "addon") == []
    findings = check_addon_static.scan_text(
        "sample.py",
        "def leak():\n    col.findNotes('deck:current')\n",
    )
    assert findings
    assert "collection-wide note search" in findings[0]


def test_ankiaddon_contains_the_runtime_and_not_the_save_folder():
    path = build()
    assert path == OUT
    assert path.is_file()
    with zipfile.ZipFile(path) as package:
        names = set(package.namelist())
    assert "manifest.json" in names
    assert "__init__.py" in names
    assert "reliquary_addon/host.py" in names
    assert "web/hud.js" in names
    assert "web/hud.css" in names
    assert "web/hud.html" in names
    assert "web/reliquary_rules.js" in names
    assert not any(name.startswith("user_files/") for name in names)
    assert not any(name.startswith("tests/") for name in names)
    assert check_addon_static.scan_zip(path) == []
