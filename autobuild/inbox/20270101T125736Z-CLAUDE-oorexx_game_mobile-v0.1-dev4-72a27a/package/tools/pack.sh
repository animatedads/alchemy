#!/bin/bash
# pack.sh -- the examples as .rxa files for ooRexx on Android, into dist/.
# Needs ANDROID_PKG (oorexx_android, for tools/rxa.rex) and GAME_CORE (oorexx_game_core_v0.1-dev8).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd); : "${ANDROID_PKG:?}" "${GAME_CORE:?}"
W=$(mktemp -d); mkdir -p "$HERE/dist"
pack() {   # name, description, further files
  d=$W/$1; mkdir -p "$d/RXA-INF"
  cp "$HERE"/src/{Game,GameStage,GameTouch,GameLoop,GameSurface,GameSound,GameDialog}.cls "$HERE/examples/$1.cls" "$HERE/examples/$1.rex" "${@:3}" "$d/"
  printf 'Rxa-Version: 1\nName: %s\nVersion: 0.1-dev4\nMain: %s.rex\nNeeds: ooDialog\nDescription: %s\nAuthor: Architecture Tom Dyer; code Claude (Opus 5.6)\nLicence: CPL 1.0\n' "$1" "$1" "$2" > "$d/RXA-INF/MANIFEST"
  REXX_PATH=$ANDROID_PKG/assets/rexx rexx "$ANDROID_PKG/tools/rxa.rex" pack "$d" "$HERE/dist/$1.rxa"
}
pack Starfall "Catch the stars, miss the rocks: stage, loop and a dragging finger"
pack Doubles "Push tiles together: swipes"
pack Hopper "Run and jump with one thumb; platform rules by ChatGPT (GPT-6.2)" "$GAME_CORE/GameCore.cls" "$GAME_CORE/Platform.cls"
pack Marble "Roll a marble through rings: a 3D world, seen from above where there is no 3D host"
