#!/usr/bin/env bash
# Host qualification only; all application I/O is via ooRexx Socket objects.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
cd "$WORK"
for i in {1..5}; do
  timeout -k 1 8 rexx "$ROOT/tests/test_native_deadline.rex" "$ROOT/src/monotonic-linux-x86_64.bridge.json $ROOT/tests/test_deadline_stream.rex" | tee "$WORK/run-$i.log"
  grep -Fx 'PASS bounded loopback stream checks=48' "$WORK/run-$i.log"
done
echo 'PASS native monotonic deadline: 240 assertions'
