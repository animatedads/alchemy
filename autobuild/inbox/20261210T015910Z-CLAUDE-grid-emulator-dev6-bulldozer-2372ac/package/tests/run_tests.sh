#!/usr/bin/env bash
# rexxos_grid_emulator v0.1-dev6 tests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9-10 Dec 2026: grid chat
# (dev1-dev5); Cornerman chat (JOB ERROR and the heartbeat check, REQ-00009333, REQ-00009387, REQ-00009413).
# job_error.scn must FAIL early on JOB ERROR; job_error_expected.scn and heartbeat.scn must PASS;
# tests/unit_jobs.rex checks MI ERROR and every class's module_version.
# Runs examples/customer_files.scn: five MUs, two jobs (one UK-RESIDENT), a kill, a freeze and thaw,
# a delayed and lossy link, a revive, residency probes.  The scenario's EXPECT lines decide; exit 0 = pass.
# Then processes.scn (one OS process per MI) and, where user namespaces are allowed, noshell.scn.
# dev6 (the bulldozer test, architecture Tom Dyer, 10 Dec 2026): bulldozer.scn (a whole site destroyed at a random
# call and phase), bulldozer_rounds.scn (four sites destroyed in one job, one per phase), bulldozer_suspend.scn (no
# lawful site left: SUSPENDED, then RESUMED when the site is rebuilt), bulldozer_processes.scn (the same with OS
# processes), grant.scn (packages a job requires run outside the MI security manager only when granted).
#   REPO_ROOT  estate repository (default: two folders above this package)
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
for d in alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev7 alchemy_objects_v0.8 newshell_llm_v0.1-dev11 oorexx_storage_fabric_v0.1-dev23; do
  [ -d "$P/$d" ] || { echo "FAIL needs packages/$d"; exit 2; }
done
WORK="$(mktemp -d "${TMPDIR:-/tmp}/grid_emu.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export GRID_EVENTS="$WORK/events.log"
echo "== scenario customer_files.scn"
"$PKG/bin/grid-emulator" "$PKG/examples/customer_files.scn" --quiet | tee "$WORK/out.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL scenario"; exit 1; }
echo "== the events file holds every line, one event per line"
n=$(grep -c ' AUDIT UK-RESIDENT items on non-UK MIs: 0;' "$GRID_EVENTS" || true)
[ "$n" = "1" ] || { echo "FAIL events file"; exit 1; }
need() { grep -qF -- "$2" "$1" || { echo "FAIL missing: $2"; exit 1; }; }
never() { if grep -qF -- "$2" "$1"; then echo "FAIL present: $2"; exit 1; fi; }
need "$WORK/out.txt" 'EXPECT-NOT ok   JOB ERROR (default)'
echo "== scenario job_error.scn must fail, early, on JOB ERROR"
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
echo "== scenario job_error_expected.scn must pass"
"$PKG/bin/grid-emulator" "$PKG/examples/job_error_expected.scn" --quiet | tee "$WORK/jx.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/jx.txt" || { echo "FAIL job_error_expected.scn"; exit 1; }
never "$WORK/jx.txt" '(default)'
echo "== scenario heartbeat.scn: a frozen live is declared down in under 6 seconds"
"$PKG/bin/grid-emulator" "$PKG/examples/heartbeat.scn" --quiet | tee "$WORK/hb.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/hb.txt" || { echo "FAIL heartbeat.scn"; exit 1; }
echo "== scenario grant.scn: required packages run outside the MI security manager only when granted"
"$PKG/bin/grid-emulator" "$PKG/examples/grant.scn" --quiet | tee "$WORK/gr.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/gr.txt" || { echo "FAIL grant.scn"; exit 1; }
for scn in bulldozer bulldozer_rounds bulldozer_suspend; do
  echo "== scenario $scn.scn: the bulldozer test"
  "$PKG/bin/grid-emulator" "$PKG/examples/$scn.scn" --quiet | tee "$WORK/$scn.txt" || true
  grep -q '^GRID SCENARIO PASS$' "$WORK/$scn.txt" || { grep -v 'admitted at' "$GRID_EVENTS" | tail -60; echo "FAIL $scn.scn"; exit 1; }
  grep -h 'PASS J1 UK-RESIDENT bulldozer\|AT J1.P1' "$GRID_EVENTS" | tail -2
done
echo "== unit_jobs.rex"
export REXX_PATH="$PKG/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev7/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src:$P/oorexx_storage_fabric_v0.1-dev23/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_jobs.rex"
echo "== (dev2 sections follow: process mode)"
echo "== scenario processes.scn: one OS process per MI, Queue Fabric MI to MU"
"$PKG/bin/grid-emulator" "$PKG/examples/processes.scn" --quiet | tee "$WORK/out2.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/out2.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL processes scenario"; exit 1; }
echo "== scenario bulldozer_processes.scn: the bulldozer test with OS processes (SIGKILL to every MI at the site)"
"$PKG/bin/grid-emulator" "$PKG/examples/bulldozer_processes.scn" --quiet | tee "$WORK/bp.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/bp.txt" || { grep -v 'admitted at' "$GRID_EVENTS" | tail -60; echo "FAIL bulldozer_processes.scn"; exit 1; }
echo "== scenario noshell.scn: the shell refused at run time inside an MI process"
if unshare -rm sh -c 'mount -t tmpfs none /usr/bin' >/dev/null 2>&1; then
  "$PKG/bin/grid-emulator" "$PKG/examples/noshell.scn" --quiet | tee "$WORK/out3.txt" || true
  grep -q '^GRID SCENARIO PASS$' "$WORK/out3.txt" || { echo "FAIL noshell scenario"; exit 1; }
  echo "== scenario newshell_grid.scn: NewShell in every MI, MIs asking each other, a kill and a revive"
  "$PKG/bin/grid-emulator" "$PKG/examples/newshell_grid.scn" --quiet | tee "$WORK/out4.txt" || true
  grep -q '^GRID SCENARIO PASS$' "$WORK/out4.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL newshell_grid scenario"; exit 1; }
else
  echo "SKIP noshell.scn and newshell_grid.scn: this host does not allow user namespaces (environmental)"
fi
echo "PASS rexxos_grid_emulator v0.1-dev6"
