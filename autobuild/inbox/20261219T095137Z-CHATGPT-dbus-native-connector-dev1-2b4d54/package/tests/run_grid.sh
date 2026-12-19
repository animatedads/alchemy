#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REPO=${ALCHEMY_REPO_ROOT:-${REPO_ROOT:-}}
GRID="$REPO/packages/rexxos_grid_emulator_v0.1-dev18/bin/grid-emulator"
[ -n "$REPO" ] && [ -f "$GRID" ] || { echo 'BLOCKED: Grid emulator dev18 missing' >&2; exit 77; }
[ -f "$ROOT/.build/libdbusoorexx.so" ] || exit 77
export REXX_PATH="$ROOT/upstream:$ROOT/examples${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$ROOT/.build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
timeout 110s "$GRID" "$ROOT/examples/connector.scn" --quiet > "$WORK/out" 2>&1 || { cat "$WORK/out"; exit 1; }
cat "$WORK/out"
grep -q '^GRID SCENARIO PASS$' "$WORK/out"
grep -q 'PASS D ANY connector-ok=3' "$WORK/out"
echo 'PASS original native connector in real Grid MI'
