#!/usr/bin/env bash
set -euo pipefail
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
: "${REPO_ROOT:?REPO_ROOT must identify the real Alchemy estate checkout}"
GRID_EMULATOR_ROOT=${GRID_EMULATOR_ROOT:-$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17}
[[ -f "$GRID_EMULATOR_ROOT/bin/grid-emulator.rex" ]] || {
  echo 'GRID_EMULATOR_NOT_INSTALLED: cannot claim grid qualification' >&2; exit 4;
}
[[ -x "$GRID_EMULATOR_ROOT/bin/grid-emulator" ]] || {
  echo 'GRID_EMULATOR_NOT_EXECUTABLE' >&2; exit 4;
}
[[ -n "${REXX_BIN:-}" && -x "$REXX_BIN" ]] || {
  echo 'REXX_BIN must identify a tested ooRexx interpreter' >&2; exit 4;
}
# Grid emulator's actual harness resolves its own dependencies. The fixture
# is a real ooRexx Grid job loaded through the JOB classfile interface.
GRID_CLOCK=${GRID_CLOCK:-REAL} REXX_PATH="$BASE/src:${REXX_PATH:-}" \
  "$GRID_EMULATOR_ROOT/bin/grid-emulator" "$BASE/tests/emulator/cloud_economics.scn"
