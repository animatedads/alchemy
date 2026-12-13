#!/bin/sh
# run_tests.sh: the crypto_wasm suites on ooRexx/WASM under Node.
# Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
#
# Kit: Node >= 22 and the npm package oorexxwasm 0.2.5 (ooRexx 5.3.0 compiled
# to WebAssembly, by Josep Maria Blasco); the estate packages
# oorexx_crypto_v0.8.6 and runtime_reference_v0.4.
#   OOREXXWASM          the runtime: node_modules/oorexxwasm, or the estate's
#                       packages/oorexxwasm_v0.2.5 (the default under Autobuild)
#   CRYPTO_SRC          oorexx_crypto_v0.8.6/src
#   RUNTIME_REFERENCE_SRC  runtime_reference_v0.4/src
# Under Autobuild the three come from ALCHEMY_REPO_ROOT. A missing one fails.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  : "${OOREXXWASM:=$ALCHEMY_REPO_ROOT/packages/oorexxwasm_v0.2.5}"
  : "${CRYPTO_SRC:=$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.6/src}"
  : "${RUNTIME_REFERENCE_SRC:=$ALCHEMY_REPO_ROOT/packages/runtime_reference_v0.4/src}"
fi
: "${OOREXXWASM:?set OOREXXWASM to node_modules/oorexxwasm}"
: "${CRYPTO_SRC:?set CRYPTO_SRC to oorexx_crypto_v0.8.6/src}"
: "${RUNTIME_REFERENCE_SRC:?set RUNTIME_REFERENCE_SRC to runtime_reference_v0.4/src}"
for d in "$OOREXXWASM/bin/rexx.js" "$CRYPTO_SRC/crypto.cls" "$RUNTIME_REFERENCE_SRC/RuntimeImplementationReference.cls"; do
  [ -f "$d" ] || { echo "FAIL missing dependency: $d"; exit 1; }
done
export CRYPTO_WASM="$ROOT/native/crypto_wasm.wasm"
export CRYPTO_WASM_LOADER="$ROOT/js/crypto_wasm_loader.js"
export PATH="$ROOT/src:$CRYPTO_SRC:$RUNTIME_REFERENCE_SRC:$PATH"
REXX="node $OOREXXWASM/bin/rexx.js"

echo "=== JavaScript self-test (published RFC vectors)"
node "$ROOT/tests/selftest.js"
cd "$ROOT/tests"
for t in test_wasm_sha test_wasm_expensive test_wasm_siphash128 test_wasm_sha256_stream test_wasm_threads t_crypto_wasm_browser; do
  echo "=== $t"
  $REXX "$t.rex"
done
echo "PASS crypto_wasm: all suites"
