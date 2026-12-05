#!/bin/sh
# Optional scene layer over an already prepared v0.28 player.
set -eu
cd "$(dirname "$0")"
[ "$#" -le 1 ] || { echo 'Usage: prepare_player.sh [prepared-player]'; exit 2; }
base=${1:-../performance_slam_v0.28/player}
[ -f "$base/body_player.js" ] || { echo 'Prepare v0.28 first'; exit 2; }
[ ! -e player ] || { echo 'Refusing to overwrite prepared player'; exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/." "$tmp/"
cp code/scene_desk.js "$tmp/"
node code/install_overlay.mjs "$tmp/body_player.js"
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'Desk off by default. Author local scene_desk.json for exact track, then ?desk=1.'
