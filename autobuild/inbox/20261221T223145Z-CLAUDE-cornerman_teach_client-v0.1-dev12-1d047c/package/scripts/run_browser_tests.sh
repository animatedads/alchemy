#!/usr/bin/env bash
# Cornerman Teach client: live teach-window checks against a real Chrome, Edge or Chromium.
# Local evidence only; not declared to Autobuild because the build host may have no browser.
# Fails if no browser is found. Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# say plainly, before building, if there is no browser to test with
if [ -z "${CORNERMAN_TEACH_BROWSER:-}" ]; then
  found=""
  for n in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable brave-browser; do
    command -v "$n" >/dev/null && { found="$n"; break; }
  done
  for p in /opt/google/chrome/chrome /opt/microsoft/msedge/msedge /usr/lib64/chromium/chromium /usr/lib/chromium/chromium; do
    [ -z "$found" ] && [ -x "$p" ] && found="$p"
  done
  if [ -z "$found" ] && command -v flatpak >/dev/null; then
    for app in com.google.Chrome com.microsoft.Edge org.chromium.Chromium com.brave.Browser; do
      if [ -z "$found" ] && { [ -d "/var/lib/flatpak/app/$app" ] || [ -d "$HOME/.local/share/flatpak/app/$app" ]; }; then found="flatpak $app"; fi
    done
  fi
  [ -n "$found" ] || { echo "FAIL environment: no Chrome, Edge or Chromium found (PATH, /opt or Flatpak); install one or set CORNERMAN_TEACH_BROWSER"; exit 1; }
  echo "browser: $found"
fi
bash "$ROOT/scripts/build.sh"
rm -rf "$ROOT/build/live-classes"
mkdir -p "$ROOT/build/live-classes"
javac --release 21 -Xlint:all -Werror -cp "$ROOT/build/classes:$ROOT/lib/*" -d "$ROOT/build/live-classes" \
  "$ROOT/src/test/java/org/rasenfalcon/cornerman/teach/TeachWindowLive.java" "$ROOT/src/test/java/org/rasenfalcon/cornerman/teach/TeachTests.java"
TESTHOME="$(mktemp -d)"
trap 'rm -rf "$TESTHOME"' EXIT
java --enable-native-access=ALL-UNNAMED -Duser.home="$TESTHOME" -cp "$ROOT/build/classes:$ROOT/build/live-classes:$ROOT/lib/*" \
  org.rasenfalcon.cornerman.teach.TeachWindowLive
