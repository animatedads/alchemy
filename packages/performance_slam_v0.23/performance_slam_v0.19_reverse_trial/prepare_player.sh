#!/bin/sh
set -eu
cd "$(dirname "$0")"
base=$(realpath ../performance_slam_v0.14_upper_body)/player
guard=$(realpath ../performance_slam_v0.18_character_collision)
[ ! -e player ] || { echo 'player already exists; refusing to replace'; exit 2; }
mkdir player
for f in audio_clock.js skin_materials.js facecap.glb xbot.fbx index.html reference_calibration.json package.json package-lock.json serve.rex skin; do cp -r "$base/$f" player/; done
cp code/body_player.js "$guard/code/collision_guard.js" "$guard/code/framing.json" "$guard/config/collision_rig.json" player/
cp audio/phoebe.wav player/audio.wav
cp audio/audio_performance.json tracks/ollie.json player/
cd player
npm ci
echo 'Run rexx serve.rex; open http://127.0.0.1:8765/?profile=ollie'
