#!/bin/sh
# Dev11: the core requires crypto.cls (journal SHA-256 delegates to the
# estate crypto class), so the pinned oorexx_crypto_v0.8.7/src must be on
# REXX_PATH for every suite. Missing crypto fails closed before any test.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${REXX:?Set REXX to your native ooRexx executable}"
if [ -z "${CRYPTO_REXX_DIR:-}" ] && [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  CRYPTO_REXX_DIR="$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.7/src"
fi
: "${CRYPTO_REXX_DIR:?Set CRYPTO_REXX_DIR to oorexx_crypto_v0.8.7/src}"
[ -f "$CRYPTO_REXX_DIR/crypto.cls" ] || { echo 'Missing pinned crypto.cls' >&2; exit 3; }
mkdir -p "$ROOT/input" "$ROOT/state"
export REXX_PATH="$ROOT/src:$CRYPTO_REXX_DIR${REXX_PATH:+:$REXX_PATH}"
"$REXX" "$ROOT/tests/test_core.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_delivery.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_policy.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_publication.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_integrity.rex" "$ROOT"
"$REXX" "$ROOT/tests/test_escalation.rex" "$ROOT"
exec "$REXX" "$ROOT/tests/test_evidence.rex" "$ROOT"
