#!/bin/sh
set -eu
PKG=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
: "${ALCHEMY_REPO_ROOT:?Must supply accepted Alchemy repo}"
EMU="$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
test -f "$EMU/bin/grid-emulator.rex" || { echo 'BLOCKED: actual Grid emulator missing' >&2; exit 2; }
test -f "$EMU/src/GridService.cls" || { echo 'BLOCKED: real Grid service authority missing' >&2; exit 2; }
export REXX_PATH="$PKG/src${REXX_PATH:+:$REXX_PATH}"
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
cd "$PKG/tests/emulator"
sh "$EMU/bin/grid-emulator" "$PKG/tests/emulator/location_service.scn"
