#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$#" = 2 ] || { echo "Usage: $0 /path/to/v0.14_upper_body /path/to/v0.16_cross_performer"; exit 2; }
base=$(realpath "$1")/player
prev=$(realpath "$2")
[ ! -e player ] || { echo "player already exists; refusing to replace"; exit 2; }
mkdir player
for f in audio_clock.js skin_materials.js facecap.glb xbot.fbx index.html reference_calibration.json package.json package-lock.json serve.rex skin; do cp -r "$base/$f" player/; done
cp code/body_player.js code/collision_guard.js code/framing.json config/collision_rig.json player/
cp "$prev/audio/audio.wav" player/
cp "$prev/tracks/an.json" player/an_before.json
cp tracks/*.json player/
cd player
npm ci
echo 'Run rexx serve.rex; open http://127.0.0.1:8765/ and select a character.'
