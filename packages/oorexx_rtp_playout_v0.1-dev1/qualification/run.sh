#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?repository root required}"
: "${OOREXX_ROOT:=/usr/local}"
P="$ALCHEMY_REPO_ROOT/packages"
export LD_LIBRARY_PATH="$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$ROOT/src:$P/rexxos_grid_emulator_v0.1-dev17/src:$P/single_time_service_v0.10.1/src:$OOREXX_ROOT/bin"
"$OOREXX_ROOT/bin/rexx" "$ROOT/tests/playout.rex"
"$OOREXX_ROOT/bin/rexx" "$ROOT/tests/grid_clock.rex"
