#!/usr/bin/env bash
set -euo pipefail
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${REXX:=rexx}"
ZIP=${1:-}
LOG=${2:-$ROOT/evidence/mvt_safety30_logging_observe.log}
WALL=${3:-0}
MAX_TICKS=${4:-300000}
PROGRESS_EVERY=${5:-25000}
if [[ -z "$ZIP" || ! -f "$ZIP" ]]; then
  echo "usage: $0 TURNKEYMVTJAY1.zip [LOG] [WALL=0|2h] [MAX_TICKS=300000] [PROGRESS_EVERY=25000]" >&2
  exit 2
fi
resolve_src() {
  local input="$1" marker="$2" label="$3"
  if [[ -z "$input" ]]; then echo "error: set $label" >&2; return 2; fi
  if [[ -f "$input/$marker" ]]; then CDPATH= cd -- "$input" && pwd; return; fi
  if [[ -f "$input/src/$marker" ]]; then CDPATH= cd -- "$input/src" && pwd; return; fi
  echo "error: cannot find $marker below $label=$input" >&2; return 2
}
ALCHEMY_SRC=$(resolve_src "${ALCHEMY_OBJECTS_ROOT:-${ALCHEMY_OBJECTS_SRC:-}}" AlchemyObject.cls ALCHEMY_OBJECTS_ROOT)
CRYPTO_SRC=$(resolve_src "${OOREXX_CRYPTO_ROOT:-${OOREXX_CRYPTO_SRC:-}}" crypto.cls OOREXX_CRYPTO_ROOT)
MSQLSHIM_SRC=$(resolve_src "${MSQLSHIM_ROOT:-${MSQLSHIM_SRC:-}}" MySQLDeflate.cls MSQLSHIM_ROOT)
LOGGING_SRC=$(resolve_src "${OOREXX_LOGGING_ROOT:-${OOREXX_LOGGING_SRC:-}}" LoggingCore.cls OOREXX_LOGGING_ROOT)
REXX_BIN=$(command -v "$REXX")
REXX_STDLIB=""; [[ -f "$(dirname -- "$REXX_BIN")/json.cls" ]] && REXX_STDLIB=$(dirname -- "$REXX_BIN")
export REXX_PATH="$ROOT:$ROOT/tests:$ALCHEMY_SRC:$CRYPTO_SRC:$MSQLSHIM_SRC:$LOGGING_SRC${REXX_STDLIB:+:$REXX_STDLIB}${REXX_PATH:+:$REXX_PATH}"
MEDIA_DIR=${MVT_TOPOLOGY_MEDIA_DIR:-${TMPDIR:-/tmp}/s370-mvt-logging-$$}
mkdir -p "$MEDIA_DIR" "$(dirname -- "$LOG")"
"$ROOT/prepare_jay_mvt_topology.sh" "$ZIP" "$MEDIA_DIR" > "$LOG.prepare"
CMD=("$REXX" "$ROOT/tests/probe_mvt_safety30_logging_observe.rex" "$MEDIA_DIR" "$LOG" "$MAX_TICKS" "$PROGRESS_EVERY")
set +e
if [[ "$WALL" == 0 ]]; then "${CMD[@]}"; rc=$?; else timeout --signal=TERM --kill-after=30s "$WALL" "${CMD[@]}"; rc=$?; fi
set -e
printf 'WRAPPER_EXIT rc=%s archive=%s wall=%s maxTicks=%s\n' "$rc" "$ZIP" "$WALL" "$MAX_TICKS" >> "$LOG"
exit "$rc"
