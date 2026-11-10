#!/usr/bin/env bash
# Build dist/reliquary.ankiaddon. Requires packages/game_js/build/reliquary_rules.js.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
python3 "$ROOT/tool/build_addon.py"
