#!/usr/bin/env bash
# Cornerman Teach client: build the jar and a self-contained app image with its own trimmed Java runtime
# (jpackage), so the user never installs Java. Run on each target OS (Linux here; Windows builds its own).
# Usage: bash scripts/package.sh [app-image|deb|rpm]   Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TYPE="${1:-app-image}"
bash "$ROOT/scripts/build.sh"
DIST="$ROOT/build/dist"
rm -rf "$DIST" "$ROOT/build/package"
mkdir -p "$DIST" "$ROOT/build/package"
cp "$ROOT"/lib/*.jar "$DIST/"
CP="$(cd "$DIST" && ls *.jar | tr '\n' ' ')"
printf 'Main-Class: org.rasenfalcon.cornerman.teach.Main\nClass-Path: %s\n' "$CP" > "$ROOT/build/manifest.txt"
jar --create --file "$DIST/cornerman-teach.jar" --manifest "$ROOT/build/manifest.txt" -C "$ROOT/build/classes" .
jpackage --type "$TYPE" --name cornerman-teach --app-version 0.1 --input "$DIST" --main-jar cornerman-teach.jar \
  --main-class org.rasenfalcon.cornerman.teach.Main --dest "$ROOT/build/package" \
  --add-modules java.base,java.desktop,java.net.http,jdk.httpserver,jdk.security.auth,java.logging,jdk.crypto.ec \
  --java-options "--enable-native-access=ALL-UNNAMED" --vendor "Rasen Falcon" --description "Cornerman Teach: teach your agents a task"
echo "package: $(ls "$ROOT/build/package")"
