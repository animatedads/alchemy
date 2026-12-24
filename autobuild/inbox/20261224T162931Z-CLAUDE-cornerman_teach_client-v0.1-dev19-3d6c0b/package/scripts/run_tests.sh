#!/usr/bin/env bash
# Cornerman Teach client: unit and local-server tests (no browser). Fails if java, javac, bash or base64 is missing.
# Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for tool in java javac bash base64 sha256sum; do
  command -v "$tool" >/dev/null || { echo "FAIL environment: $tool not found"; exit 1; }
done
bash "$ROOT/scripts/build.sh"
rm -rf "$ROOT/build/test-classes"
mkdir -p "$ROOT/build/test-classes"
find "$ROOT/src/test/java" \( -name 'TeachTests.java' -o -name 'BridgeTests.java' \) -print0 | xargs -0 javac --release 21 -Xlint:all -Werror \
  -cp "$ROOT/build/classes:$ROOT/lib/*" -d "$ROOT/build/test-classes"
# a private home for the run, so the tests never touch the real ~/.cornerman-teach
TESTHOME="$(mktemp -d)"
trap 'rm -rf "$TESTHOME"' EXIT
java --enable-native-access=ALL-UNNAMED -Duser.home="$TESTHOME" -Dcm.src="$ROOT/src/main/java/org/rasenfalcon/cornerman/teach" -Djava.awt.headless=true -cp "$ROOT/build/classes:$ROOT/build/test-classes:$ROOT/lib/*" \
  org.rasenfalcon.cornerman.teach.TeachTests
# dev16: sign-in and bridge against a stand-in service that misbehaves on purpose
java -Djava.awt.headless=true -cp "$ROOT/build/classes:$ROOT/build/test-classes" org.rasenfalcon.cornerman.teach.BridgeTests
