#!/bin/sh
set -eu
[ "$#" -eq 4 ] || { echo 'Usage: prepare_player.sh prepared-v031-player original-v031-track final-turn-track unchanged-audio';exit 2; }
base=$(realpath "$1");before=$(realpath "$2");after=$(realpath "$3");audio=$(realpath "$4")
cd "$(dirname "$0")"
[ ! -e player ] || { echo 'Refusing to overwrite player';exit 2; }
[ -f "$base/body_player.js" ] || { echo 'Missing locally prepared player';exit 2; }
tmp=$(mktemp -d .player.XXXXXX)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -a "$base/." "$tmp/"
cp "$before" "$tmp/ph_before.json";cp "$after" "$tmp/ph.json";cp "$audio" "$tmp/audio.wav"
mv "$tmp" player
trap - EXIT HUP INT TERM
