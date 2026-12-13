#!/usr/bin/env bash
# Host qualification only; no shell execution within an MI application.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?accepted estate checkout required}"
QF="$REPO_ROOT/packages/oorexx_queue_fabric_v0.9-dev10"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
for n in 1 2 3; do
  mkdir "$WORK/run-$n"
  timeout -k 2 30 rexx "$QF/tests/mi_native_bootstrap.rex" "$ROOT/tests/test_producer_proof.rex $WORK/run-$n" | tee "$WORK/run-$n.log"
  grep -Fx 'NATIVE CRYPTO PROVIDER OK' "$WORK/run-$n.log"
  grep -Fx 'PASS producer proof checks=67' "$WORK/run-$n.log"
done
echo 'PASS native producer-proof gate: 201 assertions'
