#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${REPO_ROOT:=${ALCHEMY_REPO_ROOT:-}}"
[ -n "$REPO_ROOT" ] || { echo 'FAIL requires REPO_ROOT / ALCHEMY_REPO_ROOT'; exit 2; }
grid="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev18"
[ -f "$grid/bin/grid-emulator" ] || { echo "FAIL pinned Grid dev18 not installed at $grid"; exit 2; }
REXX_BIN="${REXX_BIN:-$(command -v rexx || true)}"
[ -n "$REXX_BIN" ] && [ -x "$REXX_BIN" ] || { echo 'FAIL ooRexx interpreter missing'; exit 2; }
export REPO_ROOT REXX_BIN
echo "ESTATE_INTERPRETER $($REXX_BIN -v 2>&1 | head -1)"
# Grid service runs as ooRexx object in real isolated MI processes.
# No r13938-native claim is inferred from this scenario.
exec bash "$grid/bin/grid-emulator" "$(pwd)/estate.scn" --quiet
