#!/usr/bin/env bash
# alchemy_rto_core v0.1-dev6 tests. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
# Two processes: send.rex captures, recv.rex (a new process) reconstructs and attacks.
# Every digest and seal must be answered by Crypto's Foreign Runtime provider
# (foreign.openssl.crypto); a missing provider is a failure, never a fallback.
# Runs in a temporary copy.
#   REXX_BIN       ooRexx interpreter (default: rexx on PATH)
#   REPO_ROOT      estate repository (default: the folder above this package's parent)
#   CRYPTO_DIR     oorexx_crypto_v0.8.6
#   RUNTIME_REFERENCE_SRC  runtime_reference_v0.4/src
#   FOREIGN_RUNTIME_SRC    oorexx_foreign_runtime_v0.22.6/rexx
#   FOREIGN_RUNTIME_LIB    the folder holding libforeign_runtime.so
set -euo pipefail
SRC="$(cd "$(dirname "$0")/.." && pwd)"
REXX_BIN="${REXX_BIN:-$(command -v rexx || true)}"
[ -x "$REXX_BIN" ] || { echo "FAIL no ooRexx interpreter (set REXX_BIN)"; exit 2; }
REPO_ROOT="${REPO_ROOT:-$(cd "$SRC/../.." && pwd)}"
CRYPTO_DIR="${CRYPTO_DIR:-$REPO_ROOT/packages/oorexx_crypto_v0.8.6}"
RUNTIME_REFERENCE_SRC="${RUNTIME_REFERENCE_SRC:-$REPO_ROOT/packages/runtime_reference_v0.4/src}"
FOREIGN_RUNTIME_SRC="${FOREIGN_RUNTIME_SRC:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/rexx}"
FOREIGN_RUNTIME_LIB="${FOREIGN_RUNTIME_LIB:-$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6/build}"
need() { [ -e "$2" ] || { echo "FAIL $1 not found: $2"; exit 2; }; }
need "Crypto 0.8.6" "$CRYPTO_DIR/src/CryptoForeignRuntimeProvider.cls"
need "Crypto direct bridge" "$CRYPTO_DIR/native/openssl_direct.bridge.json"
need "Crypto compat library" "$CRYPTO_DIR/native/libcrypto_compat.so"
need "Runtime Reference v0.4" "$RUNTIME_REFERENCE_SRC/RuntimeImplementationReference.cls"
need "Foreign Runtime classes" "$FOREIGN_RUNTIME_SRC/foreign.cls"
need "Foreign Runtime library" "$FOREIGN_RUNTIME_LIB/libforeign_runtime.so"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/rto_core.XXXXXX")"
if [ "${KEEP:-0}" = "1" ]; then echo "KEEP: $WORK"; else trap 'rm -rf "$WORK"' EXIT; fi
cp -r "$SRC" "$WORK/pkg"; mkdir -p "$WORK/wire"
export REXX_PATH="$WORK/pkg/src:$WORK/pkg/tests:$CRYPTO_DIR/src:$RUNTIME_REFERENCE_SRC:$FOREIGN_RUNTIME_SRC"
export LD_LIBRARY_PATH="$FOREIGN_RUNTIME_LIB:$CRYPTO_DIR/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
echo "== interpreter: $("$REXX_BIN" -v 2>&1 | head -1)"
if grep -nE '^[[:space:]]*call[[:space:]]+\.?[A-Za-z_][A-Za-z0-9_.]*~' "$WORK"/pkg/src/*.cls "$WORK"/pkg/tests/*.rex; then echo "FAIL pitfall P7"; exit 3; fi
echo "== send (process 1)"
(cd "$WORK/pkg/tests" && "$REXX_BIN" send.rex "$WORK/wire")
echo "== receive (process 2)"
(cd "$WORK/pkg/tests" && "$REXX_BIN" recv.rex "$WORK/wire")
echo "== gate control (process 3): the pure-ooRexx path must be refused"
(cd "$WORK/pkg/tests" && "$REXX_BIN" negative.rex)
echo "== replay envelopes between replicas: epoch fence, logical identity, digest, seal, stale (process 4)"
(cd "$WORK/pkg/tests" && "$REXX_BIN" fence.rex) | tee "$WORK/fence.out"
grep -q '^RESULT pass=[0-9]* fail=0$' "$WORK/fence.out" || { echo "FAIL fence"; exit 1; }
echo "== a promoted replica rolls its sequence back with its state (process 5)"
(cd "$WORK/pkg/tests" && "$REXX_BIN" rollback.rex) | tee "$WORK/rollback.out"
grep -q '^RESULT pass=[0-9]* fail=0$' "$WORK/rollback.out" || { echo "FAIL rollback"; exit 1; }
echo "PASS alchemy_rto_core v0.1-dev6"
