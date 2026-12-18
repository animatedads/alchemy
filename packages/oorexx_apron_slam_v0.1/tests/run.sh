#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
: "${REXX_BIN:=rexx}"
"$REXX_BIN" test_geometry.rex
"$REXX_BIN" test_guards.rex
"$REXX_BIN" test_transient_motion.rex
"$REXX_BIN" test_motion_rejections.rex
"$REXX_BIN" test_road3d.rex
"$REXX_BIN" test_road_guards.rex
"$REXX_BIN" test_calibration.rex
"$REXX_BIN" test_calibration_guards.rex
"$REXX_BIN" test_sampling_envelope.rex
"$REXX_BIN" test_sampling_envelope_guards.rex
"$REXX_BIN" test_plate_exposure.rex
"$REXX_BIN" test_plate_exposure_guards.rex
"$REXX_BIN" test_maths_import.rex
