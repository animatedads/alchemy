#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
REPO="${ALCHEMY_REPO_ROOT:-${REPO_ROOT:-}}"
if [ -z "$REPO" ] || [ ! -d "$REPO/packages/rexxos_grid_emulator_v0.1-dev17" ]; then
  echo 'NOT_RUN: estate grid emulator dev17 not present. Set ALCHEMY_REPO_ROOT.' >&2
  exit 2
fi
GRID="$REPO/packages/rexxos_grid_emulator_v0.1-dev17"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/bundyslam-grid.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
# The scenario resolves job and fixture source relative to its OWN directory.
cp "$HERE/BundySlamGridJob.cls" "$HERE/bundy_grid.scn" "$HERE/bundy_cards.txt" "$WORK/"
export REPO_ROOT="$REPO"
export REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
if [ ! -x "$GRID/bin/grid-emulator" ]; then echo 'FAIL: emulator driver not executable' >&2; exit 2; fi
"$GRID/bin/grid-emulator" "$WORK/bundy_grid.scn" --quiet | tee "$WORK/out.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt"
echo 'ESTATE GRID EMULATOR BundySlam PASS (not JES)'
