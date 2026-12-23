#!/bin/sh
# Interop: the real Java client against the ooRexx server side, through a pipe (SR08 and the sync protocol).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5), 19 Dec 2026.
# Needs JDK 21 (java, javac) and packages/cornerman_teach_client_v0.1-dev9 (CORNERMAN_TEACH_CLIENT overrides).
# Called by tests/run_tests.sh, which sets REXX_PATH and LD_LIBRARY_PATH.
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd)
W="$1"
mkdir -p "$W"
R="${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}"
CLIENT="${CORNERMAN_TEACH_CLIENT:-$R/packages/cornerman_teach_client_v0.1-dev9}"
for tool in java javac; do command -v "$tool" >/dev/null || { echo "FAIL environment: $tool not found"; exit 1; }; done
[ -d "$CLIENT/src/main/java" ] || { echo "FAIL environment: client not found at $CLIENT"; exit 1; }
mkdir -p "$W/client" "$W/test"
find "$CLIENT/src/main/java" -name '*.java' > "$W/sources.txt"
javac --release 21 -nowarn -cp "$CLIENT/lib/*" -d "$W/client" @"$W/sources.txt"
javac --release 21 -Xlint:all -Werror -cp "$W/client:$CLIENT/lib/*" -d "$W/test" "$here/tests/interop/InteropTest.java"
mkdir -p "$W/home"
cd "$here"
java -Duser.home="$W/home" -cp "$W/client:$W/test:$CLIENT/lib/*" org.rasenfalcon.cornerman.teach.InteropTest \
  "$W/run" rexx tests/with_crypto.rex tests/interop/teach_pipe.rex
