#!/bin/sh
# Autobuilder-safe: executable bit is not assumed. No hidden pytest/ffmpeg.
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$PWD/src:$PWD/tests"
rexx tests/test_page_index.rex
for t in MAGIC TRUNCATED NO_BOS DUPLICATE_BOS SEQ_GAP REVERSE_GRANULE UNCLOSED NO_SOURCE_ID CHANGING_SOURCE BAD_STRIDE META_BUDGET; do
  logfile=$(mktemp)
  if rexx tests/test_reject.rex "$t" >"$logfile" 2>&1; then
    cat "$logfile" >&2
    rm -f "$logfile"
    echo "FAIL accepted $t" >&2
    exit 1
  fi
  if ! grep -q 'Error 88' "$logfile"; then
    cat "$logfile" >&2
    rm -f "$logfile"
    echo "FAIL wrong error for $t" >&2
    exit 1
  fi
  rm -f "$logfile"
  echo "PASS rejected $t"
done
rexx tests/test_snapshot.rex
for t in MALFORMED STALE_SOURCE WRONG_SIZE POINT_COUNT TRAILER OFFSET SOURCE_CHANGE_AFTER_RESTORE; do
  logfile=$(mktemp)
  if rexx tests/test_snapshot_reject.rex "$t" >"$logfile" 2>&1; then
    cat "$logfile" >&2
    rm -f "$logfile"
    echo "FAIL admitted snapshot $t" >&2
    exit 1
  fi
  if ! grep -q 'Error 88' "$logfile"; then
    cat "$logfile" >&2
    rm -f "$logfile"
    echo "FAIL wrong snapshot rejection $t" >&2
    exit 1
  fi
  rm -f "$logfile"
  echo "PASS rejected snapshot $t"
done
echo "PASS ooRexx Ogg structural sparse index and zero-source-read source-bound sidecar; codec seek separate"
