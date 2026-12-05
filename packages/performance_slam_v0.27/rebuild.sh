#!/bin/sh
# Requires genuine ooRexx with json.cls, and a C++ compiler.
set -eu
cd "$(dirname "$0")"
base=../performance_slam_v0.23
mkdir -p work tracks report
c++ -O3 -std=c++17 "$base/performance_slam_v0.18_character_collision/code/collision_kernel.cpp" -o work/collision_kernel
c++ -O3 -std=c++17 -I"$base/performance_slam_v0.18_character_collision/code" "$base/performance_slam_v0.21_trajectory_director/code/trajectory_kernel.cpp" -o work/trajectory_kernel
rexx code/compose_semantic.rex config/ph_compose.json
rexx "$base/performance_slam_v0.18_character_collision/code/collision_filter.rex" config/ph_collision.json
rexx "$base/performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex" config/ph_trajectory.json
