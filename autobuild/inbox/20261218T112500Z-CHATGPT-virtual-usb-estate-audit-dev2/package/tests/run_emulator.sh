#!/bin/bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?NOT_RUN: estate checkout required}"
EMU="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator"
[ -x "$EMU" ] || { echo 'NOT_RUN: actual dev17 grid emulator unavailable' >&2; exit 2; }
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export GRID_CLOCK=VIRTUAL GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
"$EMU" "$ROOT/estate/inventory.scn" --quiet | tee "$WORK/result.log"
grep -Fxq 'GRID SCENARIO PASS' "$WORK/result.log"
