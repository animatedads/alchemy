#!/bin/sh
# Run a complete schedule (including a measured per-cue combination).
set -eu
[ "$#" -eq 2 ] || { echo 'Usage: run_schedule.sh label schedule.json'; exit 2; }
schedule=$(realpath "$2")
cd "$(dirname "$0")"
case "$1" in *[!A-Za-z0-9_-]*|'') exit 2;; esac
path="work/$1";[ ! -e "$path" ] || { echo 'Variant already exists'; exit 2; };mkdir -p "$path"
cp "$schedule" "$path/schedule.json"
base=../performance_slam_v0.28
cal=../performance_slam_v0.23/performance_slam_v0.14_upper_body/data/body_calibration.json
rexx code/variant_config.rex "$path" "$path/schedule.json"
node code/install_composer.mjs "$base/code/compose_semantic.rex" "$path/compose.rex"
rexx "$path/compose.rex" "$path/compose.json"
rexx ../performance_slam_v0.23/performance_slam_v0.18_character_collision/code/collision_filter.rex "$path/collision_config.json"
rexx ../performance_slam_v0.23/performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex "$path/trajectory_config.json"
rexx code/measure_guarded.rex "$path/track.json" "$cal" "$path/measure.json"
