#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$#" -eq 1 ] || { echo "Usage: sh prepare_player.sh '/path/to/Y Bot.fbx'"; exit 2; }
ybot=$(realpath "$1")
expected=49b7a734bbdf4a6074f23f36b199748b92a59e1d463f7148480189b80b7d19eb
actual=$(sha256sum "$ybot" | cut -d ' ' -f 1)
[ "$actual" = "$expected" ] || { echo 'Y Bot differs from calibrated FBX; refusing to reuse calibration'; exit 2; }
base=$(realpath ../performance_slam_v0.14_upper_body)/player
guard=$(realpath ../performance_slam_v0.18_character_collision)
trial=$(realpath ../performance_slam_v0.19_reverse_trial)
[ ! -e player ] || { echo 'player already exists; refusing to overwrite'; exit 2; }
mkdir player
for f in audio_clock.js skin_materials.js facecap.glb index.html reference_calibration.json package.json package-lock.json serve.rex skin; do cp -r "$base/$f" player/; done
cp "$ybot" player/ybot.fbx
cp code/body_player.js "$guard/code/collision_guard.js" "$guard/code/framing.json" config/collision_rig.json player/
cp "$trial/audio/phoebe.wav" player/audio.wav
cp "$trial/audio/audio_performance.json" tracks/ollie.json player/
cd player
npm ci
echo 'Run rexx serve.rex; open http://127.0.0.1:8765/?profile=ollie'
