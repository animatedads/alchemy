#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${REXX:?Set REXX to your native ooRexx executable}"
mkdir -p "$ROOT/input" "$ROOT/state"
export REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
"$REXX" "$ROOT/tests/test_core.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_delivery.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_policy.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_publication.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_integrity.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_escalation.rex" "$ROOT"
if [ -z "${CRYPTO_REXX_DIR:-}" ] && [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  CRYPTO_REXX_DIR="$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.7/src"
fi
: "${CRYPTO_REXX_DIR:?Set CRYPTO_REXX_DIR to oorexx_crypto_v0.8.7/src}"
[ -f "$CRYPTO_REXX_DIR/crypto.cls" ] || { echo 'Missing pinned crypto.cls' >&2; exit 3; }
export REXX_PATH="$ROOT/src:$CRYPTO_REXX_DIR${REXX_PATH:+:$REXX_PATH}"
exec "$REXX" "$ROOT/tests/test_evidence.rex" "$ROOT"
