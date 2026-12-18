#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?ALCHEMY_REPO_ROOT not set}"
DATA_ROOT="$ALCHEMY_REPO_ROOT/packages/oorexx_slam_toprope_v0.1/examples/harbour"
POWER_SRC="$ALCHEMY_REPO_ROOT/packages/oorexx_slam_v0.1/src"
[ -f "$DATA_ROOT/harbour_heights.words" ] || { echo 'MISSING DEM'; exit 2; }
[ -f "$DATA_ROOT/harbour_water.words" ] || { echo 'MISSING W/L/X classification'; exit 2; }
[ -f "$POWER_SRC/SlamHarbourBridgeArch.cls" ] || { echo 'MISSING native bridge arch'; exit 2; }
export REXX_PATH="$PWD/src:$POWER_SRC"
mkdir -p output
rexx tests/test_native_role_guard.rex "$DATA_ROOT/harbour_water.words" "$DATA_ROOT/harbour_heights.words"
rexx tests/test_classified_words.rex "$DATA_ROOT/harbour_water.words" "$DATA_ROOT/harbour_heights.words"
rexx tests/test_native_svg_composition.rex output/compose_smoke.svg
rexx tests/test_native_real_terrain.rex "$DATA_ROOT/harbour_heights.words" "$DATA_ROOT/harbour_water.words" output/terrain_real.svg
rexx tests/test_native_harbour_scene_v042.rex "$DATA_ROOT/harbour_heights.words" "$DATA_ROOT/harbour_water.words" output/blues_pt_smoke.svg
# Do not depend on a system rasterizer; source itself is a real SVG scene.
[ -s output/blues_pt_smoke.svg ] && grep -q 'ELVIS_AHD71_CLASSIFIED_TERRAIN' output/blues_pt_smoke.svg
rexx bin/render_sydney_harbour_v042.rex "$DATA_ROOT/harbour_heights.words" "$DATA_ROOT/harbour_water.words" "$PWD/output" BLUES_PT 400
[ -s output/blues_pt_native_360.svg ]
grep -q 'stroke="none"' output/blues_pt_native_360.svg
grep -q '</svg>' output/blues_pt_native_360.svg
