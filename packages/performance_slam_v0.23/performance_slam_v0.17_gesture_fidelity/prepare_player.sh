#!/bin/sh
set -eu
cd "$(dirname "$0")"
test "$#" = 2 || { echo "Usage: $0 /path/to/v0.14_upper_body /path/to/v0.16_cross_performer"; exit 2; }
base=$(realpath "$1")/player
prev=$(realpath "$2")
test ! -e player || { echo "player already exists"; exit 2; }
mkdir player
for f in audio_clock.js skin_materials.js facecap.glb xbot.fbx index.html reference_calibration.json package.json package-lock.json serve.rex skin; do
 cp -r "$base/$f" player/
done
cp code/body_player.js code/framing.json player/
cp "$prev/audio/audio.wav" player/audio.wav
cp tracks/pw.json player/ph.json
cd player
npm ci
echo 'Run rexx serve.rex in player; open http://127.0.0.1:8765/?profile=ph'
