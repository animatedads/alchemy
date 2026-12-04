#!/bin/sh
set -eu
cd "$(dirname "$0")"
base=$(realpath ../performance_slam_v0.14_upper_body)/player
old=$(realpath ../performance_slam_v0.22_semantic_performer)
guard=$(realpath ../performance_slam_v0.18_character_collision)
trajectory=$(realpath ../performance_slam_v0.21_trajectory_director)
dest=player
[ ! -e "$dest" ] || { echo 'Prepared player already exists; refusing overwrite'; exit 2; }
mkdir "$dest"
for f in audio_clock.js skin_materials.js facecap.glb xbot.fbx index.html reference_calibration.json package.json package-lock.json serve.rex skin; do cp -r "$base/$f" "$dest/"; done
cp code/body_player.js "$trajectory/code/trajectory_guard.js" "$trajectory/code/director_camera.js" "$guard/code/collision_guard.js" "$guard/code/framing.json" "$guard/config/collision_rig.json" config/trajectory_policy_*.json "$dest/"
cp "$old/audio/audio.wav" "$old/audio/audio_performance.json" "$old/tracks/an.json" tracks/ph.json "$dest/"
cp "$old/tracks/ph.json" "$dest/ph_before.json"
cd "$dest"
npm ci
echo 'Run rexx serve.rex. Replay ?profile=ph, ?profile=ph&trial=before, or ?profile=ph&shot=close (also profile=an).'
