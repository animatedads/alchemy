#!/usr/bin/env bash
# Cornerman Teach client: compile with the JDK only (no Maven). Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
echo "build: checking pinned jars"
(cd "$ROOT/lib" && sha256sum -c --quiet SHA256SUMS)
rm -rf "$ROOT/build/classes"
mkdir -p "$ROOT/build/classes"
find "$ROOT/src/main/java" -name '*.java' -print0 | xargs -0 javac --release 21 -Xlint:all -Werror -cp "$ROOT/lib/*" -d "$ROOT/build/classes"
cp -r "$ROOT/src/main/resources/." "$ROOT/build/classes/"
echo "build: done"
