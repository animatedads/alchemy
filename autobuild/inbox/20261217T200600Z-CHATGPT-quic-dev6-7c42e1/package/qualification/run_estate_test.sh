#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REPO_ROOT=${REPO_ROOT:-$(CDPATH= cd -- "$ROOT/../.." && pwd)}
GRID=${GRID_EMULATOR_ROOT:-$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev49}
OOREXX_ROOT=${OOREXX_ROOT:-/usr/local}
export REPO_ROOT OOREXX_ROOT
export PATH="$OOREXX_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$ROOT/lib:$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$ROOT/src:$ROOT/tests:$REPO_ROOT/packages/oorexx_socket_provider/src${REXX_PATH:+:$REXX_PATH}"
test -f "$GRID/bin/grid-emulator"
timeout 120 bash "$GRID/bin/grid-emulator" "$ROOT/tests/quic_estate.scn"
