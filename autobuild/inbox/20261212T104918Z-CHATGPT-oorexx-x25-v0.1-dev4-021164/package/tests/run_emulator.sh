#!/bin/sh
# Required Autobuilder estate gate, never silently skips when estate unavailable.
set -eu
PKG=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
REPO=${ALCHEMY_REPO_ROOT:-}
if [ -z "$REPO" ] || [ ! -d "$REPO" ]; then
  echo 'NOT_RUN: ALCHEMY_REPO_ROOT is required for estate emulator' >&2; exit 77
fi
EMULATOR="$REPO/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator"
if [ ! -f "$EMULATOR" ]; then
  echo 'NOT_RUN: estate emulator dev17 unavailable; fail closed' >&2; exit 77
fi
export REPO_ROOT="$REPO"
export REXX_PATH="$PKG/src:$PKG/estate${REXX_PATH:+:$REXX_PATH}"
export GRID_CLOCK=VIRTUAL
# Scenario relative JOB files are read from the scenario's own directory.
cd "$PKG/tests/estate"
exec bash "$EMULATOR" "$PKG/tests/estate/x25_residency.scn"