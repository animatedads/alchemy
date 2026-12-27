#!/usr/bin/env bash
set -euo pipefail
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${REXX:=rexx}"
MEDIA=${1:-${MVTRES_350:-}}
LOG=${2:-$ROOT/evidence/mvt_safety29_long_run.log}
WALL=${3:-0}
MAX_TICKS=${4:-0}
PROGRESS_EVERY=${5:-100000}
IDLE_WAIT_LIMIT=${6:-1000}
PINNED_SHA=095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49
# Exact Safety29 authority guest: TURNKEYMVTJAY1(1).zip :: os360mvt/dasd/mvtres.350
# Jay Maynard February 2003 turnkey OS/360 MVT, 7,107,490 bytes, MD5 4546e62e4f77663d29d2c5fd641fb8d1.
# Do not substitute OS360RICK1.zip or another OS/360 variant.

if [[ -z "$MEDIA" || ! -f "$MEDIA" ]]; then
  echo "usage: $0 MVTRES.350 [LOG] [WALL=0|8h] [MAX_TICKS=0] [PROGRESS_EVERY=100000] [IDLE_WAIT_LIMIT=1000]" >&2
  exit 2
fi
ACTUAL_SHA=$(sha256sum "$MEDIA" | awk '{print $1}')
if [[ "$ACTUAL_SHA" != "$PINNED_SHA" ]]; then
  if [[ "${ALLOW_OTHER_MEDIA:-0}" != 1 ]]; then
    echo "error: media SHA-256 $ACTUAL_SHA does not match pinned MVTRES.350 $PINNED_SHA" >&2
    echo "set ALLOW_OTHER_MEDIA=1 and MVT_MEDIA_ID=<distinct-id> only for an intentional OS/360 variant" >&2
    exit 2
  fi
  if [[ -z "${MVT_MEDIA_ID:-}" || "${MVT_MEDIA_ID}" == MVTRES ]]; then
    echo "error: alternate media requires a distinct non-MVTRES MVT_MEDIA_ID" >&2
    exit 2
  fi
  MEDIA_ID=$MVT_MEDIA_ID
else
  MEDIA_ID=${MVT_MEDIA_ID:-MVTRES}
fi

resolve_src() {
  local input="$1" marker="$2" label="$3"
  if [[ -z "$input" ]]; then echo "error: set $label to dependency root/src" >&2; return 2; fi
  if [[ -f "$input/$marker" ]]; then CDPATH= cd -- "$input" && pwd; return; fi
  if [[ -f "$input/src/$marker" ]]; then CDPATH= cd -- "$input/src" && pwd; return; fi
  echo "error: cannot find $marker below $label=$input" >&2; return 2
}
ALCHEMY_SRC=$(resolve_src "${ALCHEMY_OBJECTS_ROOT:-${ALCHEMY_OBJECTS_SRC:-}}" AlchemyObject.cls ALCHEMY_OBJECTS_ROOT)
CRYPTO_SRC=$(resolve_src "${OOREXX_CRYPTO_ROOT:-${OOREXX_CRYPTO_SRC:-}}" crypto.cls OOREXX_CRYPTO_ROOT)
MSQLSHIM_SRC=$(resolve_src "${MSQLSHIM_ROOT:-${MSQLSHIM_SRC:-}}" MySQLDeflate.cls MSQLSHIM_ROOT)
REXX_BIN=$(command -v "$REXX")
REXX_STDLIB=""; [[ -f "$(dirname -- "$REXX_BIN")/json.cls" ]] && REXX_STDLIB=$(dirname -- "$REXX_BIN")
export REXX_PATH="$ROOT:$ROOT/tests:$ALCHEMY_SRC:$CRYPTO_SRC:$MSQLSHIM_SRC${REXX_STDLIB:+:$REXX_STDLIB}${REXX_PATH:+:$REXX_PATH}"
mkdir -p "$(dirname -- "$LOG")"
CMD=("$REXX" "$ROOT/tests/probe_mvt_long_run.rex" "$MEDIA" "$LOG" "$MAX_TICKS" "$PROGRESS_EVERY" "$IDLE_WAIT_LIMIT" "$ACTUAL_SHA" "$MEDIA_ID")

set +e
if [[ "$WALL" == 0 ]]; then
  "${CMD[@]}"
  rc=$?
else
  timeout --signal=TERM --kill-after=30s "$WALL" "${CMD[@]}"
  rc=$?
fi
set -e
printf 'WRAPPER_EXIT rc=%s media_id=%s media_sha256=%s wall=%s maxTicks=%s\n' "$rc" "$MEDIA_ID" "$ACTUAL_SHA" "$WALL" "$MAX_TICKS" >> "$LOG"
if [[ $rc -eq 124 || $rc -eq 137 || $rc -eq 143 ]]; then
  printf 'HOST_TIMEOUT_OR_TERMINATION rc=%s; last flushed PROGRESS/FIRST record above is authoritative\n' "$rc" >> "$LOG"
fi
exit "$rc"
