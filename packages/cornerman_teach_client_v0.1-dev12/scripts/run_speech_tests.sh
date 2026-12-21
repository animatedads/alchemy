#!/usr/bin/env bash
# Cornerman Teach client: speech checks against the real Vosk model and synthetic espeak-ng voices (TT25-TT27 live).
# Local evidence only: the model is not in git. Needs CORNERMAN_TEACH_VOSK_MODEL (an unpacked
# vosk-model-small-en-us-0.15), espeak-ng and ffmpeg; fails if any is missing.
# Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
[ -d "${CORNERMAN_TEACH_VOSK_MODEL:-}/am" ] || { echo "FAIL environment: set CORNERMAN_TEACH_VOSK_MODEL to the unpacked model"; exit 1; }
bash "$ROOT/scripts/build.sh"
FX="$(mktemp -d)"
trap 'rm -rf "$FX"' EXIT
bash "$ROOT/scripts/make_speech_fixtures.sh" "$FX"
mkdir -p "$ROOT/build/live-classes"
javac --release 21 -Xlint:all -Werror -cp "$ROOT/build/classes:$ROOT/lib/*" -d "$ROOT/build/live-classes" \
  "$ROOT/src/test/java/org/rasenfalcon/cornerman/teach/SpeechLive.java"
java --enable-native-access=ALL-UNNAMED -cp "$ROOT/build/classes:$ROOT/build/live-classes:$ROOT/lib/*" org.rasenfalcon.cornerman.teach.SpeechLive "$FX"
