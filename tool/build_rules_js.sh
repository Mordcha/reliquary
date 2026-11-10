#!/usr/bin/env bash
# Build reliquary_rules.js and run the Dart rules tests plus the JS golden tests.
# One invocation. Run it twice when checking for order-dependent failures.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# shellcheck disable=SC1091
source "$ROOT/tool/toolchain.env"

export FLUTTER_SUPPRESS_ANALYTICS=true

version_of() {
  local name="$1"
  local got="$2"
  local want="$3"
  if [[ "$got" != "$want" ]]; then
    echo "error: $name is '$got', tool/toolchain.env pins '$want'" >&2
    exit 1
  fi
}

dart_ver="$(dart --version 2>&1 | sed -n 's/.*Dart SDK version: \([0-9][0-9.]*\).*/\1/p' | head -1)"
flutter_ver="$(flutter --version 2>&1 | sed -n 's/^Flutter \([0-9][0-9.]*\).*/\1/p' | head -1)"
node_ver="$(node --version | sed 's/^v//')"

version_of Dart "$dart_ver" "$DART_VERSION"
version_of Flutter "$flutter_ver" "$FLUTTER_VERSION"
version_of Node "$node_ver" "$NODE_VERSION"

echo "toolchain dart=$dart_ver flutter=$flutter_ver node=$node_ver"

( cd "$ROOT/packages/game" && dart pub get && dart test )
( cd "$ROOT/packages/game_js" && dart pub get && dart test )

mkdir -p "$ROOT/packages/game_js/build"
(
  cd "$ROOT/packages/game_js"
  # -O2 keeps language semantics. -O4 turns on --trust-primitives, which can
  # diverge from the VM. --csp avoids eval so a reviewer webview can load it.
  dart compile js -O2 --csp --no-source-maps \
    -o build/reliquary_rules.js \
    bin/reliquary_rules.dart
)

bytes="$(wc -c < "$ROOT/packages/game_js/build/reliquary_rules.js" | tr -d ' ')"
gzip_bytes="$(gzip -c "$ROOT/packages/game_js/build/reliquary_rules.js" | wc -c | tr -d ' ')"
echo "reliquary_rules.js bytes=$bytes gzip=$gzip_bytes"

node --test \
  "$ROOT/packages/game_js/test/api_surface.test.mjs" \
  "$ROOT/packages/game_js/test/vectors.test.mjs"
