#!/usr/bin/env bash
# Estate emulator dev17, independently reproducible, fail-closed integration.
# Requires a complete Alchemy estate checkout; does not install dependencies.
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"
REPO_ROOT="${REPO_ROOT:-}"
if [[ -z "$REPO_ROOT" ]]; then
  echo 'FAIL REPO_ROOT must identify the full Alchemy estate checkout' >&2
  exit 69
fi
python3 "$ROOT/tests/estate_emulator/check_dependencies.py" "$REPO_ROOT"
GRID_EMULATOR="${GRID_EMULATOR:-$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator}"
if [[ ! -x "$GRID_EMULATOR" ]]; then
  echo 'FAIL rexxos_grid_emulator_v0.1-dev17 executable unavailable' >&2
  exit 69
fi
export REXX_PATH="$ROOT:$ROOT/tests/estate_emulator${REXX_PATH:+:$REXX_PATH}"
export REPO_ROOT
WORK="$(mktemp -d "${TMPDIR:-/tmp}/plan42-grid.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
set +e
"$GRID_EMULATOR" "$ROOT/tests/estate_emulator/plan42.scn" --quiet > "$WORK/scenario.log" 2>&1
rc=$?
set -e
cat "$WORK/scenario.log"
if (( rc != 0 )) || ! grep -q '^GRID SCENARIO PASS$' "$WORK/scenario.log"; then
  echo "FAIL Plan42 emulator scenario (exit $rc)" >&2
  exit 1
fi
if ! grep -q 'PASS J1 UK-RESIDENT' "$WORK/scenario.log"; then
  echo 'FAIL Plan42 UK-resident job was not accepted' >&2
  exit 1
fi
if ! grep -Fq 'EXPECT ok       PROMOTED: now RUNNING J1.P1' "$WORK/scenario.log"; then
  echo 'FAIL Plan42 simulated failover was not observed' >&2
  exit 1
fi
printf 'PASS Plan42 grid emulator dev17 UK-resident pure ooRexx facade\n'
