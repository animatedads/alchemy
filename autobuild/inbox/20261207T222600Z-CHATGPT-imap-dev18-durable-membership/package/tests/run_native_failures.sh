#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
for scenario in absent missing malformed replaced; do
  rexx tests/test_native_crypto_failure.rex "$scenario"
done
RF_NATIVE_OUTAGE=1 rexx tests/with_crypto_provider.rex tests/test_rasenfalcon_auth.rex
