#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?estate Git checkout root required}"
export REXX_PATH="$here/src:$REPO_ROOT/packages/oorexx_crypto_v0.8.5/src:$REPO_ROOT/packages/runtime_reference_v0.4/src:${REXX_PATH:-}"
cd "$here"
rexx tests/test_detached_signing_refusal.rex
rexx tests/test_detached_signing_broker_absent.rex
# Native provider and actual evidence accounting are mandatory, never skip.
rexx "$REPO_ROOT/packages/alchemy_secured_dispatch_v0.1-dev3/tests/with_crypto_provider.rex" tests/test_detached_signing_native.rex benchmark
# Portable reference is a separate explicit, optionally slow differential check.
if [[ "${NOTNOTES_TEST_PORTABLE_SIGNING:-0}" == 1 ]]; then
  rexx tests/test_detached_signing_reference.rex
fi
