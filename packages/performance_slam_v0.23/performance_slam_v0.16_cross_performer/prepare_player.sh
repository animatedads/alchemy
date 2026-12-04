#!/bin/sh
set -eu
cd "$(dirname "$0")"
test "$#" = 1 || { echo "Usage: $0 /path/to/v0.14_upper_body"; exit 2; }
base=$(realpath "$1")/player
test ! -e player || { echo "player already exists"; exit 2; }
mkdir player
for f in audio_clock.js skin_materials.js facecap.glb xbot.fbx index.html reference_calibration.json package.json package-lock.json serve.rex skin; do
 cp -r "$base/$f" player/
done
cp code/body_player.js code/framing.json player/
cp tracks/*.json audio/audio.wav player/
cd player
npm ci
echo 'Run rexx serve.rex in player; open http://127.0.0.1:8765/?profile=an or ?profile=ph'
