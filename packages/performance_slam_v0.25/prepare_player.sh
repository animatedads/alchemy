#!/bin/sh
# Reproducible additive overlay; original motion/data are untouched.
set -eu
[ "$#" -eq 1 ] || { echo "Usage: $0 /path/to/phoebe_short_hair_pack.zip"; exit 2; }
pack=$(realpath "$1")
cd "$(dirname "$0")"
[ ! -e player ] || { echo 'Prepared v0.25 player exists; refusing overwrite'; exit 2; }
base=../performance_slam_v0.23/performance_slam_v0.23_gesture_preparation
[ -d "$base/player" ] || sh "$base/prepare_player.sh"
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/player/." "$tmp/"
# Require exact original texture, without copying any of the reference images.
unzip -p "$pack" phoebe_hair_pack/phoebe_short_hair_undercut_albedo.jpg > "$tmp/phoebe_short_hair_undercut_albedo.jpg"
(cd "$tmp"; printf '%s  %s\n' d22c55253a3e7202174e94511a68a6525e89685d7af5bccb52dfb65b5aa4d2ee phoebe_short_hair_undercut_albedo.jpg | sha256sum -c -)
cp code/phoebe_hair.js code/hair_capture.js "$tmp/"
# Always start from the tracked source, not an optionally modified prepared copy.
cp "$base/code/body_player.js" "$tmp/"
node code/install_overlay.mjs "$tmp/body_player.js"
mv "$tmp" player
trap - EXIT HUP INT TERM
echo 'Run rexx serve.rex in player; ?profile=ph, ?profile=ph&hair=none, or ?profile=ph&shot=close'
