#!/usr/bin/env bash
# Autobuild host qualification only. Never executed inside an MI.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)")${REXX_PATH:+:$REXX_PATH}"
run() {
    local fixture=$1; shift
    /usr/bin/time -f 'peak_rss_kib=%M elapsed_s=%e' rexx tests/mi_native_bootstrap.rex "$ROOT/tests/$fixture $*"
}
run test_queue_mi_retention.rex "$work/manager" 3000
run test_queue_mi_sender_soak.rex "$work/sender-short" 3000 MI
run test_queue_mi_sender_soak.rex "$work/sender-long" 30000 MI
run test_queue_mi_topic_retention.rex "$work/topics" 3000
run test_lost_service_result.rex "$work/lost-result"
echo 'PASS MI retention and lost-result gate (single manager, no resets)'
