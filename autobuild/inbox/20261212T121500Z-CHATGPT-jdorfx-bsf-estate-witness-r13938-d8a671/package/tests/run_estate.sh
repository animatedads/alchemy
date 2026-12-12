#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${REPO_ROOT:?need exact estate source checkout root from Autobuilder}"
grid="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev18"
[[ -f "$grid/bin/grid-emulator" && -f "$grid/bin/grid-emulator.rex" ]] || { echo "ERROR pinned dev18 emulator unavailable at $grid"; exit 2; }
: "${OO_ROOT:=/usr/local}"
export LD_LIBRARY_PATH="$OO_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$OO_ROOT/bin/rexx" -v 2>&1 | grep -Fxq 'Open Object Rexx Version 5.3.0 r13938' || { echo 'ERROR require r13938'; exit 2; }
export REXX_BIN="$OO_ROOT/bin/rexx"
# The MI processes run the ooRexx class; shell orchestration is only the host-facing qualification harness.
bash "$grid/bin/grid-emulator" "$(pwd)/estate.scn"
