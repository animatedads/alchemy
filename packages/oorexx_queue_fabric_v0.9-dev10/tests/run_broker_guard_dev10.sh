#!/usr/bin/env bash
# Isolated host test. No estate endpoints or deployment.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
cd "$work"
for i in {1..10}; do
  timeout -k 1 5 rexx "$ROOT/tests/test_broker_guard_io.rex"
done
echo 'PASS broker guard 10 repetitions'
