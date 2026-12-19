#!/usr/bin/env bash
# run_autobuild.sh -- qualifies the NetRexx MI (rexxos_netrexx_mi) on Autobuild:
#   1. package files (SHA256SUMS) and what the run needs;
#   2. build (build.sh: netrexx_queue_fabric dev4, the MI, the cross-test classes, the launcher);
#   3. the job: Marc Remes's CustomerFile.nrx against CustomerFile.cls, every block of both grid fixtures;
#   4. RTO2 against alchemy_rto_core dev6: the wire byte-identical, admitted both ways, 13 refusals with ooRexx's codes;
#   5-6. the standby scenarios on the grid emulator (GRID_EMULATOR, default rexxos_grid_emulator_v0.1-dev59), the NetRexx
#      MI on TCP (runner=netrexx carrier=tcp, GRID_MI_RUNNER_NETREXX) and the ooRexx MIs on XTP, under noshell:
#      standby_netrexx (an ooRexx live killed, the NetRexx backup takes over) and standby_netrexx_twice (then the
#      NetRexx live killed, an ooRexx backup takes over, MI4 revived as incarnation 2);
#   7. (dev3) three_rexxes: ooRexx on TCP, the cREXX MI (rexxos_crexx_mi v0.1-dev3, built from packages/ by its own
#      build.sh, with the grid emulator's XTP core and the cREXX develop snapshot) on XTP, and the NetRexx MI on TCP;
#      one job passes from ooRexx to cREXX to NetRexx.  Each scenario: exit 0, GRID SCENARIO PASS, every block committed
#      once, no grid thread died, no JVM out of memory, no false quorum loss.
# Needs a JDK 15 or later, cc, gcc and g++ (the cREXX MI's providers), ooRexx (rexx on PATH), the NetRexx distribution
# (see build.sh) and the cREXX develop snapshot (~/Downloads/CREXX-dev-snapshot-linux-x64.zip or CREXX_SNAPSHOT_ZIP).  Nothing is written in
# the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
EMU="$P/${GRID_EMULATOR:-rexxos_grid_emulator_v0.1-dev59}"
log() { echo "$(date -u +%H:%M:%S) NETREXX-MI $*"; }
fail() { echo "$(date -u +%H:%M:%S) NETREXX-MI FAIL $*"; exit 1; }
log "== 1. package files"
sha256sum -c --quiet SHA256SUMS && log "SHA256SUMS ok"
[ -d "$EMU" ] || fail "needs $EMU"
command -v rexx > /dev/null || fail "needs ooRexx (rexx on PATH)"
command -v java > /dev/null || fail "needs a JDK"
W="$(mktemp -d "${TMPDIR:-/tmp}/netrexx_mi.XXXXXX")"
# dev4: the trap kills only this run's processes (REQ-00012937, the grid chat).  dev3 also ran pkill -f on
# "$EMU/bin/mi-process.rex", which matches every MI of that emulator version on the machine, so a grid suite running
# beside this test would lose its MIs.  As the grid emulator's run_tests.sh (dev56, emu.isolation): a process is this
# run's when GRID_WORK in its environment, or its command line, holds this run's W; every MI the emulator starts
# inherits GRID_WORK.
export GRID_WORK="$W"
mine() {      # mine PATTERN: the pids matching PATTERN that belong to this run
  local p
  for p in $(pgrep -f "$1" 2>/dev/null); do
    if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qF "GRID_WORK=$W" || tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -qF "$W"; then echo "$p"; fi
  done
}
trap 'for p in $(mine "$W/") $(mine "$EMU/bin/mi-process.rex"); do kill -9 "$p" 2>/dev/null || true; done; rm -rf "$W"' EXIT
log "== 2. build"
bash "$PKG/build.sh" "$W/out"
CP="$(cat "$W/out/classpath.txt"):$W/out/tests"
jrun() { java -cp "$CP" "$@" 2> >(grep -v '^Picked up' >&2); }
log "== 3. CustomerFile.nrx (Marc Remes, unchanged) against CustomerFile.cls, every block"
for f in mock_customers mock_uk_customers; do
  jrun CfBlocks "$EMU/examples/$f.csv" 25 > "$W/cf_n_$f.txt"
  ( cd "$PKG/tests/cross" && REXX_PATH="$EMU/examples" rexx cf_oorexx.rex "$EMU/examples/$f.csv" 25 ) > "$W/cf_o_$f.txt"
  n=$(grep -c '^BLOCK' "$W/cf_n_$f.txt" || true)
  [ "$n" -gt 0 ] || fail "CustomerFile.nrx gave no blocks for $f"
  cmp -s "$W/cf_n_$f.txt" "$W/cf_o_$f.txt" || { diff "$W/cf_n_$f.txt" "$W/cf_o_$f.txt" | head; fail "CustomerFile.nrx differs from CustomerFile.cls on $f"; }
  log "$f: $n blocks identical; $(tail -1 "$W/cf_n_$f.txt")"
done
log "== 4. RTO2 against alchemy_rto_core dev6"
export REXX_PATH="$EMU/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
mkdir -p "$W/rto"
K=$(printf 'aa%.0s' $(seq 32))
( cd "$PKG/tests/cross" && rexx rto_oorexx.rex capture "$W/rto/o.json" )
jrun RtoCross capture "$W/rto/n.json"
cmp -s "$W/rto/o.json" "$W/rto/n.json" || fail "RTO2 wire: the NetRexx capture differs from ooRexx's"
log "wire: NetRexx capture == ooRexx capture ($(wc -c < "$W/rto/n.json") bytes)"
o=$(cd "$PKG/tests/cross" && rexx rto_oorexx.rex admit "$W/rto/n.json"); echo "  $o"
echo "$o" | grep -q '^ooRexx applied: 1 idx=3 acc=75 1000 9000 12345 4911 525767003735$' || fail "ooRexx did not apply the NetRexx envelope"
n=$(jrun RtoCross admit "$W/rto/o.json" 1 "$K"); echo "  $n"
echo "$n" | grep -q '^NetRexx admitted: seq 3 committed 2 epoch 1 idx=3 acc=75 1000 9000 12345 4911 525767003735$' || fail "NetRexx did not admit the ooRexx envelope"
bash "$PKG/tests/cross/rto_refusals.sh" "$W/rto" "$CP" || fail "RTO2 refusals differ"
unset REXX_PATH
log "== 5-7. scenarios (grid emulator $(basename "$EMU"), a carrier per MI: the NetRexx MI on TCP)"
unset GRID_QF_CARRIER
export GRID_MI_RUNNER_NETREXX="$(cat "$W/out/runner.txt")"
log "MI4 runner (GRID_MI_RUNNER_NETREXX): $GRID_MI_RUNNER_NETREXX"
scenario() {  # scenario NAME -- exit 0, GRID SCENARIO PASS, and every block committed once
  log "== $1: $(sed -n '1,2p' "$PKG/tests/scenarios/$1.scn" | tr -d '#' | tr '\n' ' ')"
  set +e; "$EMU/bin/grid-emulator" "$PKG/tests/scenarios/$1.scn" > "$W/$1.out" 2>&1; rc=$?; set -e
  grep -E 'J1|KILL|REVIVE|PROMOT|AUDIT|EXPECT|SCENARIO|FAIL|THREAD DIED|MI4' "$W/$1.out" | grep -vE ' (ACK|BEAT|DELTA)\b|DIAG' || true
  if [ "$rc" -ne 0 ]; then grep -E '^MI LOG MI4' "$W/$1.out" | head -40 || true; fail "$1 exit $rc"; fi
  grep -q '^GRID SCENARIO PASS' "$W/$1.out" || fail "$1: no GRID SCENARIO PASS"
  grep -q 'J1.P1 steps 1-40 each committed once' "$W/$1.out" || fail "$1: blocks not each committed once"
  if grep -q 'THREAD DIED' "$W/$1.out"; then fail "$1: a grid thread died"; fi
  if grep -q 'insufficient memory for the Java Runtime' "$W/$1.out"; then fail "$1: the MI4 JVM ran out of address space"; fi
  if grep -q 'QUORUM LOST: sees 0 of 0' "$W/$1.out"; then fail "$1: a quorum was judged before the first VIEW"; fi
  log "$1 PASS"
}
scenario standby_netrexx
scenario standby_netrexx_twice
log "== 7. the cREXX MI (rexxos_crexx_mi v0.1-dev3, its own build.sh) for three_rexxes"
CMI="$P/rexxos_crexx_mi_v0.1-dev3"
[ -f "$CMI/build.sh" ] || fail "needs $CMI"
export GRID_XTP_NATIVE_DIR="$W/xtp-native"
XLIB="$(REPO_ROOT="$REPO_ROOT" "$EMU/bin/grid-xtp-native")" || fail "the grid emulator's XTP core did not build"
bash "$CMI/build.sh" "$W/crexx" "$(dirname "$XLIB")" > "$W/crexx-build.log" 2>&1 || { tail -20 "$W/crexx-build.log"; fail "the cREXX MI did not build"; }
export GRID_MI_RUNNER_CREXX="$(cat "$W/crexx/runner.txt")"
log "MI4 runner (GRID_MI_RUNNER_CREXX): $(echo "$GRID_MI_RUNNER_CREXX" | cut -c1-120)..."
scenario three_rexxes
grep -q 'J1.P1 steps 1-40 each committed once, run by MI3 MI4 MI1$' "$W/three_rexxes.out" || fail "three_rexxes: the job did not pass ooRexx (MI3), cREXX (MI4) and NetRexx (MI1)"
log "PASS NetRexx MI: CustomerFile.nrx identical to CustomerFile.cls, RTO2 identical to alchemy_rto_core dev6, standby takeover both ways with revive, one job through ooRexx, cREXX and NetRexx on two carriers, every block committed once"
