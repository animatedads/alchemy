#!/bin/sh
# oorexx_captcha v0.1-dev15 qualification. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
# Needs: OOREXX (prefix), ALCHEMY_PACKAGES (alchemy repo packages dir), FOREIGN_RUNTIME_LIB (dir with libforeign_runtime.so)
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OOREXX=${OOREXX:-/opt/oorexx}
P=${ALCHEMY_PACKAGES:?set ALCHEMY_PACKAGES to the alchemy packages directory}
CRYPTO=$P/oorexx_crypto_v0.8.6
export REXX_PATH="$ROOT/src:$CRYPTO/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src"
export LD_LIBRARY_PATH="${FOREIGN_RUNTIME_LIB:?set FOREIGN_RUNTIME_LIB}:$CRYPTO/native:$OOREXX/lib"
STATE=$(mktemp -d)
"$OOREXX/bin/rexx" "$ROOT/tests/test_captcha.rex" "$STATE" "$ROOT/tests/solutions" "$CRYPTO/native/openssl_direct.bridge.json"
