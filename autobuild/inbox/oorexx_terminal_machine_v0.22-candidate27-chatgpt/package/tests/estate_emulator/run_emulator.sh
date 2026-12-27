#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd -P)"
ROOT="$(cd "$HERE/../.." && pwd -P)"
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
if [[ -z "$REPO_ROOT" ]]; then
  echo 'FAIL full estate REPO_ROOT required' >&2
  exit 69
fi
export REPO_ROOT
if [[ -n "${OO_REXX_BIN:-}" ]]; then export REXX_BIN="$OO_REXX_BIN"; fi
bash "$ROOT/check_rexx_runtime.sh" "${REXX_BIN:-rexx}"
GRID_EMULATOR="${GRID_EMULATOR:-$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator}"
if [[ ! -x "$GRID_EMULATOR" ]]; then
  echo 'FAIL grid emulator dev17 unavailable' >&2
  exit 69
fi
export ALCHEMY_OBJECTS_SRC="$REPO_ROOT/packages/alchemy_objects_v0.8/src"
export CRYPTO_SRC="$REPO_ROOT/packages/oorexx_crypto_v0.1/src"
export JOURNAL_POINTED_STATE_SRC="$REPO_ROOT/packages/oorexx_journal_pointed_state_v0.1/src"
for dir in "$ALCHEMY_OBJECTS_SRC" "$CRYPTO_SRC" "$JOURNAL_POINTED_STATE_SRC"; do
  [[ -d "$dir" ]] || { echo "FAIL missing dependency $dir" >&2; exit 69; }
done
export REXX_PATH="$ROOT/src:$HERE:$ALCHEMY_OBJECTS_SRC:$CRYPTO_SRC:$JOURNAL_POINTED_STATE_SRC${REXX_PATH:+:$REXX_PATH}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/terminal-grid.XXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
set +e
"$GRID_EMULATOR" "$HERE/terminal.scn" > "$WORK/scenario.log" 2>&1
rc=$?
set -e
cat "$WORK/scenario.log"
if (( rc != 0 )) || ! grep -q '^GRID SCENARIO PASS$' "$WORK/scenario.log"; then
  echo "FAIL Terminal Machine grid scenario (exit $rc)" >&2
  exit 1
fi
grep -q 'PASS J1 UK-RESIDENT' "$WORK/scenario.log" || { echo 'FAIL UK residency not established' >&2; exit 1; }
grep -q 'PROMOTED: now RUNNING J1.P1' "$WORK/scenario.log" || { echo 'FAIL backup promotion not observed' >&2; exit 1; }
grep -q 'steps 1-5 each committed once' "$WORK/scenario.log" || { echo 'FAIL exactly-once step evidence missing' >&2; exit 1; }
grep -q 'Terminal Machine estate 5/5' "$WORK/scenario.log" || { echo 'FAIL terminal job did not pass all five checks' >&2; exit 1; }
echo 'PASS Terminal Machine grid emulator dev17'
