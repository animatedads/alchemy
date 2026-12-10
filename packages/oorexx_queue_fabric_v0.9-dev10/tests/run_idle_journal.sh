#!/usr/bin/env bash
# Host qualification only. No shell execution inside any MI workload.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
run() {
    local fixture=$1; shift
    /usr/bin/time -f 'peak_rss_kib=%M elapsed_s=%e' rexx "$ROOT/tests/mi_native_bootstrap.rex" "$ROOT/tests/$fixture $*"
}
run test_idle_interest_mesh.rex "$work/mesh" 1000 STRICT
run test_mi_streaming_replay.rex BUILD "$work/replay" 3000
run test_mi_streaming_replay.rex REPLAY "$work/replay"
mkdir -p "$work/cursor" "$work/dist-recovery"
run mi-journal/test_cursor.rex "$work/cursor" 3000
(cd "$work/dist-recovery"; run test_queue_distributed_topic_recovery.rex MI)
echo 'PASS idle mesh convergence and strict MI streaming recovery'
