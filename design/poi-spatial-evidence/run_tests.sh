#!/bin/sh
# Run against an explicitly selected, extracted runtime and Wire3D archive.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${OOREXX_RUNTIME_ROOT:?Path to extracted usr/local of r13196 runtime}"
: "${WIRE3D_ROOT:?Path to extracted dev29.25 Wire3D root}"
MATHS_ROOT="$WIRE3D_ROOT/dependencies/oorexx_maths_v0.8/oorexx_maths_v0.8/rexx"
export PATH="$OOREXX_RUNTIME_ROOT/bin:$PATH"
export LD_LIBRARY_PATH="$OOREXX_RUNTIME_ROOT/lib"
# Deliberately replace inherited REXX_PATH to avoid independent loose packages.
export REXX_PATH="$ROOT/src:$WIRE3D_ROOT/src:$MATHS_ROOT:$OOREXX_RUNTIME_ROOT/bin"
rexx -v
for t in test_projection test_poi_scene test_demo test_keynote_fixture; do
  rexx "$ROOT/tests/$t.rex"
done
rexx "$WIRE3D_ROOT/tests/test_maths3d_integration.rex"
node "$WIRE3D_ROOT/tests/test_renderer_math.mjs"
node --input-type=module --check < "$ROOT/web/workbench.js"
