#!/bin/sh
# One cohort, same phrase/audio fixture and physical guards as v0.27.
set -eu
[ "$#" -eq 2 ] || { echo "Usage: $0 /path/to/adapted-cohort /path/to/expression_library.json";exit 2; }
cohort=$(realpath "$1"); expr=$(realpath "$2")
cd "$(dirname "$0")"
mkdir -p work report tracks
base=../performance_slam_v0.23
v27=../performance_slam_v0.27
rexx code/adapt_expression.rex "$base/performance_slam_v0.23_gesture_preparation/config/compiled_author_cues.json" "$expr" "$cohort/cues.json"
rexx code/trial_config.rex "$cohort"
c++ -O3 -std=c++17 "$base/performance_slam_v0.18_character_collision/code/collision_kernel.cpp" -o work/collision_kernel
c++ -O3 -std=c++17 -I"$base/performance_slam_v0.18_character_collision/code" "$base/performance_slam_v0.21_trajectory_director/code/trajectory_kernel.cpp" -o work/trajectory_kernel
rexx code/compose_semantic.rex work/trial_compose.json
rexx "$base/performance_slam_v0.18_character_collision/code/collision_filter.rex" "$v27/config/ph_collision.json"
rexx "$base/performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex" "$v27/config/ph_trajectory.json"
