#!/usr/bin/env bash
# Cornerman Teach client: live teach-window checks against a real Chrome, Edge or Chromium.
# Local evidence only; not declared to Autobuild because the build host may have no browser.
# Fails if no browser is found. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
bash "$ROOT/scripts/build.sh"
rm -rf "$ROOT/build/live-classes"
mkdir -p "$ROOT/build/live-classes"
javac --release 21 -Xlint:all -Werror -cp "$ROOT/build/classes:$ROOT/lib/*" -d "$ROOT/build/live-classes" \
  "$ROOT/src/test/java/org/rasenfalcon/cornerman/teach/TeachWindowLive.java" "$ROOT/src/test/java/org/rasenfalcon/cornerman/teach/TeachTests.java"
TESTHOME="$(mktemp -d)"
trap 'rm -rf "$TESTHOME"' EXIT
java -Duser.home="$TESTHOME" -cp "$ROOT/build/classes:$ROOT/build/live-classes:$ROOT/lib/*" \
  org.rasenfalcon.cornerman.teach.TeachWindowLive
