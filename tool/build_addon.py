#!/usr/bin/env python3
"""Zip the add-on into dist/reliquary.ankiaddon.

The compiled rules bundle is copied in first. user_files is not packaged, so an
update does not replace a reviewer's wallet.
"""

from __future__ import annotations

import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "addon"
BUNDLE = ROOT / "packages/game_js/build/reliquary_rules.js"
OUT = ROOT / "dist/reliquary.ankiaddon"

INCLUDE_ROOTS = ("__init__.py", "manifest.json", "reliquary_addon", "web")


def build() -> Path:
    if not BUNDLE.is_file():
        raise SystemExit(f"missing {BUNDLE}; run tool/build_rules_js.sh")
    destination = ADDON / "web" / "reliquary_rules.js"
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(BUNDLE, destination)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    if OUT.exists():
        OUT.unlink()
    with zipfile.ZipFile(OUT, "w", compression=zipfile.ZIP_DEFLATED) as package:
        for name in INCLUDE_ROOTS:
            path = ADDON / name
            if path.is_file():
                package.write(path, name)
                continue
            for file in sorted(path.rglob("*")):
                if not file.is_file():
                    continue
                if "__pycache__" in file.parts or file.suffix == ".pyc":
                    continue
                package.write(file, file.relative_to(ADDON).as_posix())
    return OUT


def main() -> None:
    path = build()
    print(f"wrote {path} ({path.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
