#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuilder repository root required}"
EMU="$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
MATHS="$ALCHEMY_REPO_ROOT/packages/oorexx_maths_v0.21/rexx"
test -f "$EMU/bin/grid-emulator"
test -f "$MATHS/MathsBootstrap.cls"
export REXX_PATH="$ROOT/rexx:$MATHS"
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
command -v rexx >/dev/null
bash "$EMU/bin/grid-emulator" "$ROOT/estate/track_job.scn"
