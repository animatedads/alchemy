#!/usr/bin/env bash
# run_autobuild.sh -- qualifies the NetRexx MI (rexxos_netrexx_mi) on Autobuild:
#   1. package files (SHA256SUMS) and what the run needs;
#   2. build (build.sh: netrexx_queue_fabric dev4, the MI, the cross-test classes, the launcher);
#   3. the job: Marc Remes's CustomerFile.nrx against CustomerFile.cls, every block of both grid fixtures;
#   4. RTO2 against alchemy_rto_core dev6: the wire byte-identical, admitted both ways, 13 refusals with ooRexx's codes;
#   5-6. the standby scenarios on the grid emulator (GRID_EMULATOR, default rexxos_grid_emulator_v0.1-dev55) with
#      GRID_QF_CARRIER=tcp, MI4 started through its runner hook (runner=netrexx, GRID_MI_RUNNER_NETREXX) under noshell:
#      standby_netrexx (an ooRexx live killed, the NetRexx backup takes over) and standby_netrexx_twice (then the
#      NetRexx live killed, an ooRexx backup takes over, MI4 revived as incarnation 2).  Each: exit 0, GRID SCENARIO
#      PASS, every block committed once, no grid thread died, no MI4 JVM out of memory, no false quorum loss.
# Needs a JDK 15 or later, cc, ooRexx (rexx on PATH), the NetRexx distribution (see build.sh).  Nothing is written in
# the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
EMU="$P/${GRID_EMULATOR:-rexxos_grid_emulator_v0.1-dev55}"
log() { echo "$(date -u +%H:%M:%S) NETREXX-MI $*"; }
fail() { echo "$(date -u +%H:%M:%S) NETREXX-MI FAIL $*"; exit 1; }
log "== 1. package files"
sha256sum -c --quiet SHA256SUMS && log "SHA256SUMS ok"
[ -d "$EMU" ] || fail "needs $EMU"
command -v rexx > /dev/null || fail "needs ooRexx (rexx on PATH)"
command -v java > /dev/null || fail "needs a JDK"
W="$(mktemp -d "${TMPDIR:-/tmp}/netrexx_mi.XXXXXX")"
trap 'pkill -9 -f "$W/" 2>/dev/null || true; pkill -9 -f "$EMU/bin/mi-process.rex" 2>/dev/null || true; rm -rf "$W"' EXIT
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
log "== 5-6. standby scenarios (grid emulator $(basename "$EMU"), GRID_QF_CARRIER=tcp, runner=netrexx)"
export GRID_QF_CARRIER=tcp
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
log "PASS NetRexx MI: CustomerFile.nrx identical to CustomerFile.cls, RTO2 identical to alchemy_rto_core dev6, standby takeover both ways with revive, every block committed once"
