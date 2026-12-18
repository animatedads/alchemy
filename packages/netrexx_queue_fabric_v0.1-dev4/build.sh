#!/usr/bin/env bash
# build.sh OUT -- builds netrexx_queue_fabric into OUT (never into the repository):
#   1. checks the NetRexx 5.20 Beta1 distribution (~/Downloads/NetRexx-5.20-Beta1.zip, or NETREXX_ZIP) by SHA-256
#      and unpacks it into OUT/netrexx;
#   2. compiles src/org/rexxla/queuefabric/*.nrx with NetRexxC into OUT/classes and packs OUT/netrexx-queue-fabric.jar;
#   3. compiles the tests against it.
# Needs a JDK 15 or later (Ed25519 and ChaCha20 are the JDK's own).
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"
ZIP="${NETREXX_ZIP:-$HOME/Downloads/NetRexx-5.20-Beta1.zip}"
SUM=4560ce3c65ef8bb87e62b58cac7d6bfb3736461c7c98775144fdb084dc065167
step() { echo "$(date -u +%H:%M:%S) BUILD $*"; }
step "NetRexx distribution: $ZIP"
[ -f "$ZIP" ] || { echo "BUILD FAIL: the NetRexx distribution is missing: $ZIP" >&2; exit 2; }
echo "$SUM  $ZIP" | sha256sum -c - || { echo "BUILD FAIL: $ZIP is not NetRexx 5.20 Beta1" >&2; exit 2; }
command -v javac > /dev/null || { echo "BUILD FAIL: needs a JDK (javac)" >&2; exit 2; }
rm -rf "$OUT/netrexx" "$OUT/work" "$OUT/classes"
mkdir -p "$OUT/netrexx" "$OUT/work" "$OUT/classes"
step "JDK: $(java -version 2>&1 | grep -v "Picked up" | head -1)"
step "unpacking NetRexx"
unzip -q -o "$ZIP" -d "$OUT/netrexx" 2> /dev/null || true        # one example's name has a local/central mismatch
NRXC="$OUT/netrexx/lib/NetRexxF.jar"; NRXR="$OUT/netrexx/runlib/NetRexxR.jar"
[ -f "$NRXC" ] && [ -f "$NRXR" ] || { echo "BUILD FAIL: NetRexxF.jar or NetRexxR.jar not in the distribution" >&2; exit 2; }
nrxc() {  # nrxc DIR CLASSPATH FILE... -- compile in DIR; NetRexxC writes no class if any file in the call fails
  local dir="$1" cp="$2"; shift 2
  ( cd "$dir" && java -cp "$NRXC:$cp" org.netrexx.process.NetRexxC -nologo -utf8 -sourcedir "$@" ) > "$OUT/nrxc.log" 2>&1 \
    || { sed 's/\x1b\[[0-9;]*m//g' "$OUT/nrxc.log" | grep -v 'Picked up' >&2; echo "BUILD FAIL: NetRexxC $*" >&2; exit 1; }
  sed 's/\x1b\[[0-9;]*m//g' "$OUT/nrxc.log" | grep -E '^Compilation of' || true
}
step "compiling org.rexxla.queuefabric"
cp -r "$PKG/src/." "$OUT/work/"
nrxc "$OUT/work" "." $(cd "$OUT/work" && echo org/rexxla/queuefabric/*.nrx)
( cd "$OUT/work" && find org -name '*.class' -exec cp --parents {} "$OUT/classes" \; )
jar cf "$OUT/netrexx-queue-fabric.jar" -C "$OUT/classes" org
step "compiling the tests"
mkdir -p "$OUT/tests"
cp "$PKG/tests/QfCryptoTest.nrx" "$PKG/tests/cross/QfCrossTest.nrx" "$PKG/tests/cross/QfJournalCross.nrx" "$PKG/tests/cross/QfSocketCross.nrx" "$OUT/tests/"
nrxc "$OUT/tests" "$OUT/netrexx-queue-fabric.jar" QfCryptoTest.nrx QfCrossTest.nrx QfJournalCross.nrx QfSocketCross.nrx
echo "$NRXR:$OUT/netrexx-queue-fabric.jar" > "$OUT/classpath.txt"
step "done: $OUT/netrexx-queue-fabric.jar ($(find "$OUT/classes" -name '*.class' | wc -l) classes)"
