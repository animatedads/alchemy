#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="${ALCHEMY_REPO_ROOT:?}"
export REPO_ROOT
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev9"
export REXX_PATH="$HERE:$P/oorexx_imap_v0.1-dev18/src${REXX_PATH:+:$REXX_PATH}"
rexx -v
rexx "$HERE/test_service.rex"
for s in takeover suspend; do
  work="$(mktemp -d)"
  export GRID_WORK="$work"
  export GRID_EVENTS="$work/events.log"
  trap 'rm -rf "$work"' EXIT
  bash "$GRID/bin/grid-emulator" "$HERE/$s.scn" --quiet
  grep -F "PASS MAIL UK-RESIDENT service: 16 requests answered in order" "$GRID_EVENTS"
  grep -F "0 UNCERTAIN, not repeated; no external effect twice" "$GRID_EVENTS"
  grep -F "AUDIT UK-RESIDENT items on non-UK MIs: 0" "$GRID_EVENTS"
  if [[ "$s" == takeover ]]; then
    grep -F "DUPLICATE MAIL.P1 request r6" "$GRID_EVENTS"
  else
    grep -F "SUSPENDED MAIL.P1 UK-RESIDENT" "$GRID_EVENTS"
    grep -F "RESUMED MAIL.P1" "$GRID_EVENTS"
  fi
  cat "$GRID_EVENTS"
  rm -rf "$work"
  trap - EXIT
done
