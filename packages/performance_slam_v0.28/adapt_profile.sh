#!/bin/sh
# Run with ooRexx and learner v0.2.5 src/vendor on REXX_PATH.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: $0 /path/to/private-adapter-config.json";exit 2; }
cfg=$(realpath "$1")
cd "$(dirname "$0")"
# The config contains private source identity. Do not commit it.
rexx code/adapt_landmarks.rex "$cfg"
out=$(rexx code/config_output.rex "$cfg")
# A zero-admission cohort must remain a zero-admission cohort.
# No retarget output is required for an empty capture.
rexx code/require_admission.rex "$out/spec.json"
base=../performance_slam_v0.23/performance_slam_v0.17_gesture_fidelity/code
rexx "$base/retarget_reference_ik.rex" "$out/spec.json" "$out/motion.json"
rexx "$base/audit_motion.rex" "$out/spec.json" "$out/motion.json" "$out/candidates.json" "$out/traits.json"
node tests/check_capture.cjs "$out"
