#!/usr/bin/env bash
set -euo pipefail
: "${GRID_ROOT:?Pinned emulator required}"
PKG="$(pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log" REXX_PATH="$PKG"
bash "$GRID_ROOT/bin/grid-emulator" "$PKG/tests/scope.scn" --quiet | tee "$WORK/out"
grep -Fxq 'GRID SCENARIO PASS' "$WORK/out"
