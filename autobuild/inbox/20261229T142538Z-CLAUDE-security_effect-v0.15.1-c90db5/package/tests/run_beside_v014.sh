#!/usr/bin/env bash
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export REXX_PATH="${SECURITY_V014:?}/src:$ROOT/src:$ROOT/tests:$ALCHEMY_ROOT/src:$CRYPTO_ROOT/src:$POLICY_ROOT/src${REXX_PATH:+:$REXX_PATH}"
rexx "$ROOT/tests/test_v015_beside_v014.rex"
