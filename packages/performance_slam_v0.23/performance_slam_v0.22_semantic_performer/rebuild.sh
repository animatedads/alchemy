#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p work
for tag in an ph; do
 rexx code/compose_semantic.rex "config/${tag}_compose.json"
 rexx code/compose_semantic.rex "config/${tag}_ablation.json"
 rexx ../performance_slam_v0.18_character_collision/code/collision_filter.rex "config/${tag}_collision.json"
 rexx ../performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex "config/${tag}_trajectory.json"
done
