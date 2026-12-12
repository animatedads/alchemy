#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
export REXX_PATH="$PWD/src:${REXX_PATH:-}"
rexx tests/mi-tasks.rex
REPO_ROOT="$ALCHEMY_REPO_ROOT" bash "$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator" "$PWD/tests/mi-tasks.scn"
