#!/bin/sh
# Run one bounded feedback schedule through the unchanged native guards.
set -eu
[ "$#" -eq 4 ] || { echo 'Usage: run_variant.sh label current-plan current-measures warp|shift|transition:gain'; exit 2; }
current=$(realpath "$2");measures=$(realpath "$3")
cd "$(dirname "$0")"
case "$1" in *[!A-Za-z0-9_-]*|'') exit 2;; esac
path="work/$1";[ ! -e "$path" ] || { echo 'Variant already exists'; exit 2; };mkdir -p "$path"
base=../performance_slam_v0.28
cal=../performance_slam_v0.23/performance_slam_v0.14_upper_body/data/body_calibration.json
strategy=${4%:*};gain=${4#*:}
rexx code/retime_plan.rex "$base/report/ph_plan.json" "$current" "$measures" "$strategy" "$gain" "$path/schedule.json"
rexx code/variant_config.rex "$path" "$path/schedule.json"
node code/install_composer.mjs "$base/code/compose_semantic.rex" "$path/compose.rex"
rexx "$path/compose.rex" "$path/compose.json"
rexx ../performance_slam_v0.23/performance_slam_v0.18_character_collision/code/collision_filter.rex "$path/collision_config.json"
rexx ../performance_slam_v0.23/performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex "$path/trajectory_config.json"
rexx code/measure_guarded.rex "$path/track.json" "$cal" "$path/measure.json"
