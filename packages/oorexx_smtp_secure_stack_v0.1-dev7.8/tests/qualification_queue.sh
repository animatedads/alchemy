#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/tests/runtime_env.sh"
WORK="$(mktemp -d)"
pid=
cleanup() {
  if [ -n "$pid" ]; then kill -KILL "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  rm -r "$WORK"
}
trap cleanup EXIT
export SMTP_TEST_TMP="$WORK"
cd "$ROOT"
"${REXX_BIN:-rexx}" tests/test_queue_worker.rex
mkdir "$WORK/fence"
"${REXX_BIN:-rexx}" tests/test_spool_fence_process.rex hold "$WORK/fence" "$WORK/ready" &
pid=$!
for _ in $(seq 1 100); do [ -s "$WORK/ready" ] && break; sleep .05; done
[ -s "$WORK/ready" ]
"${REXX_BIN:-rexx}" tests/test_spool_fence_process.rex busy "$WORK/fence"
kill -KILL "$pid"
wait "$pid" 2>/dev/null || true
pid=
"${REXX_BIN:-rexx}" tests/test_spool_fence_process.rex acquire "$WORK/fence"
