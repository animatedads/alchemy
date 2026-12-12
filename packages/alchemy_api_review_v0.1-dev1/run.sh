#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${REPO_ROOT:?absolute estate checkout required}"
export REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}"
"${REXX_BIN:-rexx}" tests/local.rex
GRID_WORK=$(mktemp -d)
export GRID_WORK GRID_EVENTS="$GRID_WORK/events.log"
trap 'rm -rf "$GRID_WORK"' EXIT
awk '{print $2,$4,$1}' evidence/website.txt > "$GRID_WORK/pairs"
rc=0
"${REXX_BIN:-rexx}" compare.rex < "$GRID_WORK/pairs" > "$GRID_WORK/out" || rc=$?
test "$rc" = 1
grep -Fx 'TOTAL 73 6 3 3 0' "$GRID_WORK/out"
printf '%s\n' '- - same' '- - same' > "$GRID_WORK/bad"
rc=0
"${REXX_BIN:-rexx}" compare.rex < "$GRID_WORK/bad" || rc=$?
test "$rc" = 2
bash "$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev18/bin/grid-emulator" "$PWD/review.scn"
