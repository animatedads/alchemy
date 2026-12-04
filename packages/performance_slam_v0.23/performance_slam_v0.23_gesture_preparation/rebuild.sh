#!/bin/sh
set -eu
cd "$(dirname "$0")"
old=../performance_slam_v0.22_semantic_performer
mkdir -p work
rexx code/author_cues.rex examples/poem_author_events.jsonl config/affect_presets.json "$old/audio/words.json" config/compiled_author_cues.json work/spoken.txt
rexx code/compose_semantic.rex config/ph_compose.json
rexx ../performance_slam_v0.18_character_collision/code/collision_filter.rex config/ph_collision.json
rexx ../performance_slam_v0.21_trajectory_director/code/trajectory_filter.rex config/ph_trajectory.json
