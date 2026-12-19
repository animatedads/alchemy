#!/usr/bin/env bash
# build.sh OUT -- builds the NetRexx MI into OUT (never into the repository):
#   1. netrexx_queue_fabric v0.1-dev4 (packages/netrexx_queue_fabric_v0.1-dev4, its own build.sh) into OUT/qf: the
#      NetRexx 5.20 Beta1 distribution (~/Downloads/NetRexx-5.20-Beta1.zip, or NETREXX_ZIP, checked by SHA-256) and
#      netrexx-queue-fabric.jar;
#   2. src/*.nrx (the MI, RTO2, and Marc Remes's CustomerFile.nrx unchanged) into OUT/netrexx-mi.jar;
#   3. the cross-test classes (tests/cross/*.nrx) into OUT/tests;
#   4. native/netrexx-mi-launch.c with cc into OUT/netrexx-mi-launch;
#   5. OUT/runner.txt: the one-line MI command for GRID_MI_RUNNER_NETREXX (grid emulator dev55, GRID_QF_CARRIER=tcp),
#      the launcher first (under noshell only its folder and java's need be seen), then java by its absolute path.
# The JVM flags keep the MI's address space near 320 MB, under the grid's "memory 512" ceiling (ulimit -v): a 32 MB
# heap, C1 only with one compiler thread, a serial GC, 16 MB of code cache and class space; one malloc arena (the
# launcher).  Measured: 320 MB starts, 256 MB does not.  Needs a JDK 15 or later and cc.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")" && pwd)"
OUT="$1"
REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
QFP="$REPO_ROOT/packages/netrexx_queue_fabric_v0.1-dev4"
step() { echo "$(date -u +%H:%M:%S) BUILD $*"; }
[ -x "$QFP/build.sh" ] || [ -f "$QFP/build.sh" ] || { echo "BUILD FAIL: needs $QFP" >&2; exit 2; }
command -v cc > /dev/null || { echo "BUILD FAIL: needs a C compiler (cc) for the launcher" >&2; exit 2; }
mkdir -p "$OUT"
step "== netrexx_queue_fabric v0.1-dev4 (its own build.sh)"
bash "$QFP/build.sh" "$OUT/qf"
NRXC="$OUT/qf/netrexx/lib/NetRexxF.jar"; NRXR="$OUT/qf/netrexx/runlib/NetRexxR.jar"; QFJ="$OUT/qf/netrexx-queue-fabric.jar"
nrxc() {  # nrxc DIR CLASSPATH FILE... -- compile in DIR; NetRexxC writes no class if any file in the call fails.
  # NetRexxC also exits non-zero for a warning (Marc's CustomerFile.nrx has one: report's a is set but not used), so
  # the verdict is NetRexxC's own line for each file: every file named must say "successful".
  local dir="$1" cp="$2"; shift 2
  ( cd "$dir" && java -cp "$NRXC:$cp" org.netrexx.process.NetRexxC -nologo -utf8 -sourcedir "$@" ) > "$OUT/nrxc.log" 2>&1 || true
  sed 's/\x1b\[[0-9;]*m//g' "$OUT/nrxc.log" | grep -v 'Picked up' > "$OUT/nrxc.txt"
  local ok; ok=$(grep -cE "^Compilation of '.*' successful" "$OUT/nrxc.txt" || true)
  if [ "$ok" -ne $# ] || grep -qE '^Compilation of .* failed' "$OUT/nrxc.txt"; then
    cat "$OUT/nrxc.txt" >&2; echo "BUILD FAIL: NetRexxC $* ($ok of $# compiled)" >&2; exit 1
  fi
  grep -E '^Compilation of|Warning' "$OUT/nrxc.txt" || true
}
step "== the NetRexx MI"
rm -rf "$OUT/mi" "$OUT/tests"; mkdir -p "$OUT/mi" "$OUT/tests"
cp "$PKG"/src/*.nrx "$OUT/mi/"
nrxc "$OUT/mi" "$QFJ" $(cd "$OUT/mi" && echo *.nrx)
( cd "$OUT/mi" && jar cf "$OUT/netrexx-mi.jar" *.class )
step "== the cross-test classes"
cp "$PKG"/tests/cross/*.nrx "$OUT/tests/"
nrxc "$OUT/tests" "$QFJ:$OUT/netrexx-mi.jar" $(cd "$OUT/tests" && echo *.nrx)
step "== the launcher"
cc -O2 -Wall -o "$OUT/netrexx-mi-launch" "$PKG/native/netrexx-mi-launch.c"
# the real java binary, from the JVM's own java.home.  Not readlink -f of the java on PATH: where /usr/bin/java goes
# through an alternatives dispatcher that picks its program by argv[0] (alts, on the Autobuild host), the resolved
# file is the dispatcher, not java (dev1 failed so).  java.home is also outside /usr/bin, which noshell hides.
JHOME="$(java -XshowSettings:properties -version 2>&1 | sed -n 's/^ *java\.home = //p' | head -1)"
JAVA="$JHOME/bin/java"
[ -n "$JHOME" ] && [ -x "$JAVA" ] || { echo "BUILD FAIL: cannot find the JDK's java (java.home '$JHOME')" >&2; exit 1; }
"$JAVA" -version > /dev/null 2>&1 || { echo "BUILD FAIL: $JAVA -version does not run" >&2; exit 1; }
CP="$NRXR:$QFJ:$OUT/netrexx-mi.jar"
echo "$CP" > "$OUT/classpath.txt"
echo "$OUT/netrexx-mi-launch $JAVA -Xmx32m -Xss512k -XX:+UseSerialGC -XX:ReservedCodeCacheSize=16m -XX:CompressedClassSpaceSize=16m -XX:MaxMetaspaceSize=48m -XX:-UsePerfData -XX:TieredStopAtLevel=1 -XX:CICompilerCount=1 -XX:ErrorFile=$OUT/hs_err_netrexx_mi_%p.log -cp $CP MiNetRexx" > "$OUT/runner.txt"
step "done; JDK $("$JAVA" -version 2>&1 | grep -v 'Picked up' | head -1); MI command: $(cat "$OUT/runner.txt")"
