#!/bin/sh
# Native estate emulator qualification, not a mock. REQUIRE exact host closure.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${REPO_ROOT:?REPO_ROOT must name accepted Alchemy estate checkout}"
EMU="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
if [ ! -f "$EMU/bin/grid-emulator" ]; then
  echo "BLOCKED: required estate emulator dev17 is not available: $EMU" >&2
  exit 3
fi
if [ ! -d "$REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6" ]; then
  echo 'BLOCKED: estate Foreign Runtime dev22.6 missing' >&2
  exit 3
fi
export REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
export GRID_CLOCK=VIRTUAL GRID_SEED=42
REXX_BIN=${REXX_BIN:-rexx}
export REXX_BIN
exec bash "$EMU/bin/grid-emulator" "$ROOT/examples/mah_grid_failover.scn"
