#!/bin/sh
# Run ONLY against accepted estate GridEmulator. No private data and no mocks.
# Autobuilder should execute this on the qualifying estate host.
set -eu
cd "$(dirname "$0")/../.."
PACKAGE_ROOT=$(pwd)
: "${ALCHEMY_REPO_ROOT:?A checked-out Alchemy estate main is required}"
EMU="$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
[ -f "$EMU/bin/grid-emulator.rex" ] || { echo 'BLOCKED: estate emulator dev17 not present'; exit 2; }
command -v rexx >/dev/null || { echo 'BLOCKED: native ooRexx not on PATH'; exit 2; }
: "${GRID_CLOCK:=REAL}"
export GRID_CLOCK GRID_SEED=42
export REPO_ROOT="$ALCHEMY_REPO_ROOT" REXX_BIN="$(command -v rexx)"
export REXX_PATH="$PACKAGE_ROOT/src:$PACKAGE_ROOT/examples${REXX_PATH:+:$REXX_PATH}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT HUP INT TERM
export GRID_WORK="$work" GRID_EVENTS="$work/events.log"
for scenario in grid_residency grid_failover; do
  : > "$GRID_EVENTS"
  rc=0
  bash "$EMU/bin/grid-emulator" "$PACKAGE_ROOT/examples/$scenario.scn" --quiet > "$work/$scenario.out" 2>&1 || rc=$?
  if [ "$rc" != 0 ] || ! grep -q '^GRID SCENARIO PASS$' "$work/$scenario.out"; then
    echo "FAIL emulator $scenario exit=$rc"
    tail -80 "$work/$scenario.out"
    exit 1
  fi
  grep -q 'AUDIT UK-RESIDENT items on non-UK MIs: 0' "$work/$scenario.out" || { echo "FAIL residency audit $scenario"; exit 1; }
  echo "PASS estate emulator $scenario zone/fencing/geometry"
done
