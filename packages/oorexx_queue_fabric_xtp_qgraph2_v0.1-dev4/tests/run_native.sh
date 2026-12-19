#!/usr/bin/env bash
# Private host qualification only, not MI application code.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?accepted estate checkout required}"
P="$REPO_ROOT/packages"
EMU="$P/rexxos_grid_emulator_v0.1-dev22"
WORK=$(mktemp -d)
a= b=
cleanup() {
  for pid in "$a" "$b"; do
    if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  done
  rm -rf "$WORK"
}
trap cleanup EXIT
export GRID_XTP_NATIVE_DIR="$WORK/xtp-native"
XLIB=$("$EMU/bin/grid-xtp-native")
export LD_LIBRARY_PATH="$XLIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native:${LD_LIBRARY_PATH:-}"
export REXX_PATH="$ROOT/src:$P/oorexx_queue_fabric_graph_codecs_v0.1-dev3/src:$P/oorexx_queue_fabric_v0.9-dev13/src:$EMU/src:$P/oorexx_xtp_v0.1-dev38/rexx:$P/oorexx_socket_provider/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/alchemy_objects_v0.8/src:$(dirname "$(command -v rexx)")"
export GRID_QF_CARRIER=xtp-udp
rexx "$ROOT/tests/test_runtime_boundary.rex" | tee "$WORK/runtime-boundary.log"
grep -E '^PASS QGRAPH2 runtime boundary checks=[0-9]+' "$WORK/runtime-boundary.log"
rexx "$ROOT/tests/test_direct_graph.rex" | tee "$WORK/direct.log"
grep -E '^PASS QGRAPH2 checks=[0-9]+' "$WORK/direct.log"
test "$(git hash-object "$EMU/src/QueueXtpListener.cls")" = 02e5f1b3b693bd4a3a99475c5c1946918154088f
test "$(git hash-object "$EMU/src/ObjectQueueXTPTransport.cls")" = 719ecef92d1bc88ec67bf05f190471b25aa7e287
rexx "$ROOT/tests/test_compact.rex" | tee "$WORK/codec.log"
grep -Fx 'PASS compact frame checks=23' "$WORK/codec.log"
KEY=$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')
test "${#KEY}" = 64
mkdir "$WORK/run"
timeout -k 2 120 rexx "$ROOT/tests/compact_task.rex" "A B 3 $KEY $WORK/run" >"$WORK/a.log" 2>&1 &
a=$!
timeout -k 2 120 rexx "$ROOT/tests/compact_task.rex" "B A 3 $KEY $WORK/run" >"$WORK/b.log" 2>&1 &
b=$!
set +e
wait "$a"; ra=$?; a=
wait "$b"; rb=$?; b=
set -e
cat "$WORK/a.log" "$WORK/b.log"
test "$ra" = 0 && test "$rb" = 0
grep -E '^RESULT A sent 3 of 3 .* received 3 of 3; in order 1' "$WORK/a.log"
grep -E '^RESULT B sent 3 of 3 .* received 3 of 3; in order 1' "$WORK/b.log"
grep -q $'\t4\tudp\t127.0.0.1:' "$WORK/run/routes.tsv"
echo 'PASS compact XTP/UDP two-task 8k persistent binary messages'
mkdir "$WORK/stream"
timeout -k 2 150 rexx "$ROOT/tests/stream_task.rex" "A B 3 $KEY $WORK/stream" >"$WORK/sa.log" 2>&1 &
a=$!
timeout -k 2 150 rexx "$ROOT/tests/stream_task.rex" "B A 3 $KEY $WORK/stream" >"$WORK/sb.log" 2>&1 &
b=$!
set +e
wait "$a"; ra=$?; a=
wait "$b"; rb=$?; b=
set -e
cat "$WORK/sa.log" "$WORK/sb.log"
test "$ra" = 0 && test "$rb" = 0
grep -E '^RESULT A sent 3 of 3 .* received 3 of 3; in order 1' "$WORK/sa.log"
grep -E '^RESULT B sent 3 of 3 .* received 3 of 3; in order 1' "$WORK/sb.log"
echo 'PASS stream XTP/UDP two-task 1k 16k 64k persistent binary messages'
rexx "$ROOT/tests/test_binary_deliver.rex" | tee "$WORK/binary.log"
grep -Fx 'PASS binary deliver checks=39' "$WORK/binary.log"
mkdir "$WORK/qgraph2"
timeout -k 2 180 rexx "$ROOT/tests/qgraph2_task.rex" "A B 4 $KEY $WORK/qgraph2" >"$WORK/qa.log" 2>&1 &
a=$!
timeout -k 2 180 rexx "$ROOT/tests/qgraph2_task.rex" "B A 4 $KEY $WORK/qgraph2" >"$WORK/qb.log" 2>&1 &
b=$!
set +e
wait "$a"; ra=$?; a=
wait "$b"; rb=$?; b=
set -e
cat "$WORK/qa.log" "$WORK/qb.log"
test "$ra" = 0 && test "$rb" = 0
grep -E '^RESULT A sent 4 of 4 .* received 4 of 4; in order 1' "$WORK/qa.log"
grep -E '^RESULT B sent 4 of 4 .* received 4 of 4; in order 1' "$WORK/qb.log"
echo 'PASS QGRAPH2 native XTP/UDP binary DELIVER 1k 40k 64k 128k'
