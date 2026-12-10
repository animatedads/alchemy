#!/usr/bin/env bash
# alchemy_rto_pair v0.1-dev1 tests. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
# The LIVE/SPARE runtime against a hand-driven wire; all crypto through the Foreign Runtime
# (a missing provider is a failure, never a fallback). Runs in a temporary copy.
#   REXX_BIN   ooRexx interpreter (default: rexx on PATH)
#   REPO_ROOT  estate repository (default: the folder above this package's parent)
#   RTO_CORE_DIR, CRYPTO_DIR, RUNTIME_REFERENCE_SRC, FOREIGN_RUNTIME_SRC, FOREIGN_RUNTIME_LIB
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
REXX_BIN="${REXX_BIN:-$(command -v rexx || true)}"
[ -x "$REXX_BIN" ] || { echo "FAIL no ooRexx interpreter (set REXX_BIN)"; exit 2; }
REPO_ROOT="${REPO_ROOT:-$(cd "$SRC/../.." && pwd)}"
RTO_CORE_DIR="${RTO_CORE_DIR:-$REPO_ROOT/packages/alchemy_rto_core_v0.1-dev6}"
CRYPTO_DIR="${CRYPTO_DIR:-$REPO_ROOT/packages/oorexx_crypto_v0.8.6}"
RUNTIME_REFERENCE_SRC="${RUNTIME_REFERENCE_SRC:-$REPO_ROOT/packages/runtime_reference_v0.4/src}"
FOREIGN_RUNTIME_SRC="${FOREIGN_RUNTIME_SRC:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/rexx}"
FOREIGN_RUNTIME_LIB="${FOREIGN_RUNTIME_LIB:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/build}"
need() { [ -e "$2" ] || { echo "FAIL $1 not found: $2"; exit 2; }; }
need "RTO core dev6" "$RTO_CORE_DIR/src/AlchemyClusteredApp.cls"
need "RTO core's crypto gate" "$RTO_CORE_DIR/tests/RtoFastCrypto.cls"
need "Crypto 0.8.6" "$CRYPTO_DIR/src/CryptoForeignRuntimeProvider.cls"
need "Crypto compat library" "$CRYPTO_DIR/native/libcrypto_compat.so"
need "Runtime Reference v0.4" "$RUNTIME_REFERENCE_SRC/RuntimeImplementationReference.cls"
need "Foreign Runtime classes" "$FOREIGN_RUNTIME_SRC/foreign.cls"
need "Foreign Runtime library" "$FOREIGN_RUNTIME_LIB/libforeign_runtime.so"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/rto_pair.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
cp -r "$SRC" "$WORK/pkg"
export REXX_PATH="$WORK/pkg/src:$WORK/pkg/tests:$RTO_CORE_DIR/src:$RTO_CORE_DIR/tests:$CRYPTO_DIR/src:$RUNTIME_REFERENCE_SRC:$FOREIGN_RUNTIME_SRC"
export LD_LIBRARY_PATH="$FOREIGN_RUNTIME_LIB:$CRYPTO_DIR/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
echo "== interpreter: $("$REXX_BIN" -v 2>&1 | head -1)"
(cd "$WORK/pkg/tests" && "$REXX_BIN" pair.rex) | tee "$WORK/pair.out"
grep -q '^RESULT pass=[0-9]* fail=0$' "$WORK/pair.out" || { echo "FAIL alchemy_rto_pair"; exit 1; }
echo "PASS alchemy_rto_pair v0.1-dev1"
