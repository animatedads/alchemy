#!/usr/bin/env bash
# rexxos_grid_emulator v0.1-dev2 tests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5): dev1 grid chat; dev2
# (JOB ERROR, REQ-00009333) Cornerman chat, 9 Dec 2026.
#   1. examples/customer_files.scn: five MUs, two jobs (one UK-RESIDENT), a kill, a freeze and thaw, a delayed and
#      lossy link, a revive, residency probes.  Its EXPECT lines decide; JOB ERROR is a default EXPECT-NOT.
#   2. examples/job_error.scn must FAIL, early, for the right reasons (sealed expectations E1-E5, E7).
#   3. examples/job_error_expected.scn must PASS.
#   4. examples/heartbeat.scn: heartbeats checked every second (dev1 checked about every 10 s: NUMERIC DIGITS 9).
#   5. tests/unit_dev2.rex: MI ERROR on an MI thread (E6); module_version and module_lastChanged (E8).
#   REPO_ROOT  estate repository (default: two folders above this package)
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
for d in alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7; do
  [ -d "$P/$d" ] || { echo "FAIL needs packages/$d"; exit 2; }
done
WORK="$(mktemp -d "${TMPDIR:-/tmp}/grid_emu.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
need() { grep -qF -- "$2" "$1" || { echo "FAIL missing: $2"; exit 1; }; }
never() { if grep -qF -- "$2" "$1"; then echo "FAIL present: $2"; exit 1; fi; }

echo "== 1. scenario customer_files.scn"
export GRID_EVENTS="$WORK/events.log"
"$PKG/bin/grid-emulator" "$PKG/examples/customer_files.scn" --quiet | tee "$WORK/out.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt" || { echo "FAIL scenario customer_files.scn"; exit 1; }
need "$WORK/out.txt" 'EXPECT-NOT ok   JOB ERROR (default)'
echo "== the events file holds every line, one event per line"
n=$(grep -c ' AUDIT UK-RESIDENT items on non-UK MIs: 0;' "$GRID_EVENTS" || true)
[ "$n" = "1" ] || { echo "FAIL events file"; exit 1; }
unset GRID_EVENTS

echo "== 2. scenario job_error.scn must fail, early, on JOB ERROR"
t0=$(date +%s)
set +e; "$PKG/bin/grid-emulator" "$PKG/examples/job_error.scn" > "$WORK/je.txt" 2>&1; rc=$?; set -e
t1=$(date +%s); grep -v 'committed, mirrored' "$WORK/je.txt" | tail -12
[ "$rc" = "1" ] || { echo "FAIL job_error.scn exit $rc, want 1"; exit 1; }
[ $((t1-t0)) -lt 80 ] || { echo "FAIL job_error.scn took $((t1-t0))s: it waited for TIMEOUT 90"; exit 1; }
need "$WORK/je.txt" 'EXPECT ok       PROMOTED: now RUNNING G.P1'
need "$WORK/je.txt" 'EXPECT ok       PASS G ANY sum=1830'
need "$WORK/je.txt" 'JOB ERROR E.P1 step 1 88.900: JOB_TEST_RAISE (StepJob row 1)'
need "$WORK/je.txt" 'JOB ERROR H.P1 HOST 93.900: class NoSuchJob is not in the job'
need "$WORK/je.txt" 'FAILED E.P1 on '
need "$WORK/je.txt" 'FAIL E JOB ERROR in E.P1 step 1'
need "$WORK/je.txt" 'FAIL H JOB ERROR in H.P1 HOST'
need "$WORK/je.txt" 'EXPECT-NOT FAILED JOB ERROR (default)'
need "$WORK/je.txt" 'GRID SCENARIO FAIL'
never "$WORK/je.txt" 'PROMOTED: now RUNNING E.P1'
never "$WORK/je.txt" 'PROMOTED: now RUNNING H.P1'
never "$WORK/je.txt" 'did not finish'
never "$WORK/je.txt" 'MI ERROR'
echo "PASS job_error.scn failed as it must, in $((t1-t0))s"

echo "== 3. scenario job_error_expected.scn must pass"
"$PKG/bin/grid-emulator" "$PKG/examples/job_error_expected.scn" --quiet | tee "$WORK/jx.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/jx.txt" || { echo "FAIL job_error_expected.scn"; exit 1; }
never "$WORK/jx.txt" '(default)'

echo "== 4. scenario heartbeat.scn: a frozen live is declared down in under 6 seconds"
"$PKG/bin/grid-emulator" "$PKG/examples/heartbeat.scn" --quiet | tee "$WORK/hb.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/hb.txt" || { echo "FAIL heartbeat.scn"; exit 1; }

echo "== 5. unit_dev2.rex"
export REXX_PATH="$PKG/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_dev2.rex"
echo "PASS rexxos_grid_emulator v0.1-dev2"
