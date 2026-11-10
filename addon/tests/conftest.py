"""Put the add-on package on sys.path. Do not import Anki."""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ADDON = ROOT / "addon"
for entry in (ROOT, ADDON):
    if str(entry) not in sys.path:
        sys.path.insert(0, str(entry))
