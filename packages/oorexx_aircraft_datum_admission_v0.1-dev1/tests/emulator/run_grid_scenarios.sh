#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
root=$(pwd)
: "${ALCHEMY_REPO_ROOT:?An accepted Alchemy checkout is required}"
emu="$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
[ -f "$emu/bin/grid-emulator" ] || { echo 'BLOCKED: GridEmulator dev17 missing'; exit 2; }
command -v rexx >/dev/null || { echo 'BLOCKED: native ooRexx missing'; exit 2; }
export REPO_ROOT="$ALCHEMY_REPO_ROOT" REXX_BIN="$(command -v rexx)"
export REXX_PATH="$root/src:$root/examples${REXX_PATH:+:$REXX_PATH}"
export GRID_CLOCK=REAL GRID_SEED=42
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
export GRID_WORK="$work" GRID_EVENTS="$work/events.log"
for scenario in grid_residency grid_failover; do
  : > "$GRID_EVENTS"
  rc=0
  bash "$emu/bin/grid-emulator" "$root/examples/$scenario.scn" --quiet > "$work/out" 2>&1 || rc=$?
  if [ "$rc" != 0 ] || ! grep -q '^GRID SCENARIO PASS$' "$work/out"; then
    echo "FAIL $scenario exit=$rc"; tail -80 "$work/out"; exit 1
  fi
  grep -q 'AUDIT UK-RESIDENT items on non-UK MIs: 0' "$GRID_EVENTS" || { echo "FAIL audit $scenario"; exit 1; }
  echo "PASS estate $scenario"
done
