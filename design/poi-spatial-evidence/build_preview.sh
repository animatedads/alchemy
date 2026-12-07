#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${OOREXX_RUNTIME_ROOT:?Path to extracted usr/local of r13196 runtime}"
: "${WIRE3D_ROOT:?Path to extracted dev29.25 Wire3D root}"
test "$#" -eq 1
DEST=$1
# Refuse an existing destination; never replace other deployed content.
mkdir "$DEST"
DEST=$(CDPATH= cd -- "$DEST" && pwd)
export PATH="$OOREXX_RUNTIME_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$OOREXX_RUNTIME_ROOT/lib"
export REXX_PATH="$ROOT/src:$WIRE3D_ROOT/src:$WIRE3D_ROOT/dependencies/oorexx_maths_v0.8/oorexx_maths_v0.8/rexx:$OOREXX_RUNTIME_ROOT/bin"
cp "$ROOT/web/index.html" "$ROOT/web/workbench.js" "$WIRE3D_ROOT/web/wire3d.js" "$DEST/"
rexx "$ROOT/examples/generate_demo.rex" "$DEST/scene.json"
printf '%s\n' "Synthetic preview generated in $DEST. Use loopback-only static serving for local development."
