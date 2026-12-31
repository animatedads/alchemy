#!/usr/bin/env bash
# rexxos_grid_emulator v0.1-dev71 tests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9-10 Dec 2026: grid chat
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
PKG="${GRID_GATE_PKG:-$(cd "$(dirname "$0")/.." && pwd)}"
# dev60 (Tom Dyer, 19 Dec 2026: "our autobuild tests need to be slightly less ... comprehensive for this component.
# as a 1h autobuild causes other tasks a bit of a headache").  Two tiers:
#   GRID_SUITE=gate  Autobuild's: one test of each mechanism, about a quarter of the time.  It first checks
#                    tests/FULL_RUN.txt: the full suite must have passed, parts A and B, on this very tree (the
#                    digest of every file but the *.md files and FULL_RUN.txt itself); otherwise it refuses.
#   full (default)   every section, run in the grid chat's workspace before every submission.  With
#                    GRID_FULL_RUN_RECORD=FILE a passing part is recorded there (then copied into tests/FULL_RUN.txt).
# Sections between #@FULL-BEGIN and #@FULL-END run only in the full suite; the gate lists each one it leaves out.
# The digest is taken before any test runs (a test's leftovers, e.g. Python's __pycache__, must not move it; and
# Python is told not to write bytecode into the package at all).
export PYTHONDONTWRITEBYTECODE=1
tree_digest() { (cd "$PKG" && find . -type f ! -name FULL_RUN.txt ! -name '*.md' ! -name '*.pyc' ! -path '*/__pycache__/*' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum | cut -c1-64); }
GRID_TREE_DIGEST="$(tree_digest)"
if [ -n "${GRID_GATE_FILTERED:-}" ]; then rm -f "$0"; fi    # the gate's filtered copy of this script, read already
if [ "${GRID_SUITE:-full}" = gate ] && [ -z "${GRID_GATE_FILTERED:-}" ]; then
  d="$GRID_TREE_DIGEST"; fr="$PKG/tests/FULL_RUN.txt"
  if ! grep -qx "tree $d" "$fr" 2>/dev/null || ! grep -q '^passed A ' "$fr" || ! grep -q '^passed B ' "$fr"; then
    echo "FAIL the full suite has no record of passing parts A and B on this tree ($d): run tests/run_tests.sh in full first"; exit 1
  fi
  echo "GATE tree $d passed the full suite:"; grep '^passed ' "$fr"
  g="$(mktemp /tmp/grid_gate.XXXXXX)"
  awk '/^ *#@FULL-BEGIN/{s=1;next} /^ *#@FULL-END/{s=0;next} !s' "$0" > "$g"
  awk '/^ *#@FULL-BEGIN/{s=1;next} /^ *#@FULL-END/{s=0;next} s && /echo "== /' "$0" | sed 's/^ *echo "== /GATE leaves to the full suite: /; s/"$//'
  GRID_GATE_FILTERED=1 GRID_GATE_PKG="$PKG" exec bash "$g" "$@"
fi
GRID_T0=$SECONDS
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
for d in rexxos_umi_ga_v0.1-dev2.1 alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev13 alchemy_objects_v0.8 newshell_llm_v0.1-dev14 oorexx_storage_fabric_v0.1-dev23 single_time_service_v0.10.1 oorexx_xtp_v0.1-dev38 oorexx_socket_provider oorexx_operational_degradation_planner_v0.1-dev5; do
  [ -d "$P/$d" ] || { echo "FAIL needs packages/$d"; exit 2; }
done
# dev15: the leftovers of earlier grid emulator runs (dev6-dev14 never removed their storage roots, process and
# inner-grid directories) are removed first, before this run writes anything: only these names, only this user's,
# only older than 60 minutes (no run of the suite is that long, so a run in progress is never touched).  Removal
# approved by the operator, Tom Dyer, 11 Dec 2026, after the build host's /tmp quota ran out.  Then what else uses
# that filesystem is listed, read-only, for the operator.
T="${TMPDIR:-/tmp}"
echo "== grid emulator leftovers in $T (older than 60 min, this user's)"
n=$(find "$T" -maxdepth 1 \( -name 'grid-emu-storage.*' -o -name 'grid-emu.*' -o -name 'grid-lpar.*' -o -name 'grid_emu.*' -o -name 'grid_virtual.*' \) -user "$(id -un)" -mmin +60 2>/dev/null | wc -l)
echo "removing $n"
find "$T" -maxdepth 1 \( -name 'grid-emu-storage.*' -o -name 'grid-emu.*' -o -name 'grid-lpar.*' -o -name 'grid_emu.*' -o -name 'grid_virtual.*' \) -user "$(id -un)" -mmin +60 -exec rm -rf {} + 2>/dev/null || true
df -h "$T" | tail -1
echo "== the largest entries left in $T (read-only, for the operator)"
du -sh "$T"/* 2>/dev/null | sort -h | tail -15 || true
WORK="$(mktemp -d "${TMPDIR:-/tmp}/grid_emu.XXXXXX")"
# dev8: on exit, end any MI process this package started (a driver that crashed leaves them running)
# dev56: this run's processes only.  Two runs side by side (Autobuild with more than one slot, or parts A and B of one
# submission at once) must not kill or count each other's: a process is this run's when GRID_WORK in its environment,
# or its command line, holds this run's WORK (every MI, µMI guest and inner grid started here inherits GRID_WORK).
mine() {      # mine PATTERN: the pids matching PATTERN that belong to this run
  local p
  for p in $(pgrep -f "$1" 2>/dev/null); do
    if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qF "GRID_WORK=$WORK" || tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null | grep -qF "$WORK"; then echo "$p"; fi
  done
}
trap 'for p in $(mine "$PKG/bin/mi-process.rex") $(mine "$PKG/examples/lpar_inner.scn"); do kill -9 "$p" 2>/dev/null || true; done; rm -rf "$WORK"' EXIT
# dev22: Queue Fabric between MI processes and MUs runs over XTP sessions on UDP; XTP dev38's native library is built
# once here, in this run's work folder (never in the repository), and every run below uses it.
echo "== XTP dev38 native library (bin/grid-xtp-native, in the work folder)"
export GRID_XTP_NATIVE_DIR="$WORK/xtp-native"
XLIB="$(REPO_ROOT="$REPO_ROOT" "$PKG/bin/grid-xtp-native")"
echo "built $XLIB/liboorexx_xtp_native.so"
# positive SCENARIO: the scenario must exit 0 AND print GRID SCENARIO PASS (dev8, REQ-00009569: a PASS line alone
# is not enough).  A crash (exit 128 or more) is named by its signal.
positive() {
  local scn="$1"; local out="$WORK/$scn.txt"; local rc
  # dev16: on the host the work directory once vanished mid-run (the last scenario found no events file); say so at
  # the first scenario that finds it gone, with the time, instead of failing later for a reason that is not its own
  if [ ! -d "$WORK" ]; then echo "WORK VANISHED: $WORK is gone before $scn.scn at $(date -u +%H:%M:%S)"; ls -ld "${TMPDIR:-/tmp}"/grid_emu.* 2>&1 | head -5; mkdir -p "$WORK"; fi
  set +e; "$PKG/bin/grid-emulator" "$PKG/examples/$scn.scn" --quiet 2>&1 | tee "$out"; rc=${PIPESTATUS[0]}; set -e
  if [ "$rc" != "0" ] || ! grep -q '^GRID SCENARIO PASS$' "$out"; then
    grep -v 'admitted at\| ADMITTED ' "$GRID_EVENTS" | tail -60
    echo "-- failover history (dev14: the tail alone lost the start of a split on the host):"
    grep -E 'PROMOT|STALE|STANDS DOWN|stands down|NEW BACKUP|PAIRED|BACKUP  |lost its backup|NO HEARTBEAT|SEES |FREEZE|THAW|KILL|REFUSED PUBLISH|RESENT|SUSPENDED|RESUMED' "$GRID_EVENTS" | tail -120
    if [ "$rc" -ge 128 ]; then echo "CRASH $scn.scn: the driver died on signal $((rc-128))"; fi
    echo "FAIL $scn.scn (exit $rc)"; exit 1
  fi
}
export GRID_EVENTS="$WORK/events.log"
# dev15: every run's disks, roots and process directories go under WORK, removed on exit (they were left in TMPDIR)
export GRID_WORK="$WORK"
echo "== work space: $WORK"
# dev62: the host as the suite starts, and a scenario's transport story when it fails (dev61 failed once on Autobuild
# in rexxes_carriers.scn with sends stalled for seconds, and never here: the next such failure must say why)
hostload() { echo "host: $(nproc 2>/dev/null) CPUs, load $(cut -d' ' -f1-3 /proc/loadavg 2>/dev/null), $(free -m 2>/dev/null | awk '/^Mem:/{print $7" MB available"}')"; }
hostload
transport_story() {   # LOG: why a process-mode scenario did not finish
  hostload
  echo "transport: $(grep -c 'not accepted, resending' "$1") sends not accepted, $(grep -c 'SEND FAILED' "$1") SEND FAILED, $(grep -c 'STALLED' "$1") STALLED, $(grep -c 'NO HEARTBEAT' "$1") lost heartbeats, $(grep -c 'PROMOTED: now' "$1") takeovers"
  grep -E 'KILL MI|REVIVE|PROMOTED: now|NO HEARTBEAT|not accepted, resending|works again|SEND FAILED|STALE:' "$1" | head -60 | cut -c1-220
  echo "-- the log's last lines:"; tail -25 "$1" | cut -c1-220
}
df -h "$WORK" | tail -1; df -i "$WORK" | tail -1
# dev15: storage roots that earlier versions (dev6-dev14) left behind are counted, not removed (see README)
old=$(find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'grid-emu-storage.*' -type d 2>/dev/null | wc -l)
[ "$old" -gt 0 ] && echo "NOTE $old storage root(s) left by earlier emulator runs in ${TMPDIR:-/tmp} ($(du -sch "${TMPDIR:-/tmp}"/grid-emu-storage.* 2>/dev/null | tail -1 | cut -f1)); not removed by this test"
need() { grep -qF -- "$2" "$1" || { echo "FAIL missing: $2"; exit 1; }; }
never() { if grep -qF -- "$2" "$1"; then echo "FAIL present: $2"; exit 1; fi; }
# dev32: the suite outgrew one 50-minute Autobuild test (dev31 timed out at 3000 s on service_store_processes).
# GRID_PART=A runs the first half, GRID_PART=B the second; unset, both, as before.
if [ "${GRID_PART:-all}" != B ]; then
echo "== scenario customer_files.scn"
positive customer_files; cp "$WORK/customer_files.txt" "$WORK/out.txt"
echo "== the events file holds every line, one event per line"
n=$(grep -c ' AUDIT UK-RESIDENT items on non-UK MIs: 0;' "$GRID_EVENTS" || true)
[ "$n" = "1" ] || { echo "FAIL events file"; exit 1; }
need "$WORK/out.txt" 'EXPECT-NOT ok   JOB ERROR (default)'
#@FULL-BEGIN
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
positive job_error_expected; cp "$WORK/job_error_expected.txt" "$WORK/jx.txt"
never "$WORK/jx.txt" '(default)'
echo "== scenario heartbeat.scn: a frozen live is declared down in under 6 seconds"
positive heartbeat
echo "== scenario grant.scn: required packages run outside the MI security manager only when granted"
positive grant
for scn in bulldozer bulldozer_rounds bulldozer_suspend bulldozer_ack; do
  echo "== scenario $scn.scn: the bulldozer test"
  positive "$scn"
  grep -h 'PASS J1 UK-RESIDENT bulldozer\|ADMISSIONS J1' "$GRID_EVENTS" | tail -2
done
echo "== negative control: bulldozer_ack.scn with stale ACKs counted must FAIL the admission audit"
set +e; GRID_NEGATIVE_CONTROL=stale-acks "$PKG/bin/grid-emulator" "$PKG/examples/bulldozer_ack.scn" --quiet > "$WORK/neg.txt" 2>&1; rc=$?; set -e
[ "$rc" = "1" ] || { tail -20 "$WORK/neg.txt"; echo "FAIL the negative control exited $rc, want 1"; exit 1; }
need "$GRID_EVENTS" 'FAIL admission counted'
need "$WORK/neg.txt" 'GRID SCENARIO FAIL'
echo "PASS the negative control failed as it must"
# dev9: resident services (architecture Tom Dyer; coding Claude (Fable 5.2))
for scn in service service_suspend; do
  echo "== scenario $scn.scn: a resident service"
  positive "$scn"
  grep -h 'PASS LEDGER' "$GRID_EVENTS" | tail -1
done
echo "== negative control: service.scn with the UNCERTAIN rule off must FAIL (an external effect happens twice)"
set +e; GRID_NEGATIVE_CONTROL=redo-uncertain "$PKG/bin/grid-emulator" "$PKG/examples/service.scn" --quiet > "$WORK/neg2.txt" 2>&1; rc=$?; set -e
[ "$rc" = "1" ] || { tail -20 "$WORK/neg2.txt"; echo "FAIL the service negative control exited $rc, want 1"; exit 1; }
need "$GRID_EVENTS" 'external effect r120/statement happened 2 times'
need "$WORK/neg2.txt" 'GRID SCENARIO FAIL'
echo "PASS the service negative control failed as it must"
# dev10: service state in the Storage Fabric (Claude (Opus 5.5); asked by the IMAP chat, REQ-00009849)
for scn in service_store service_store_commit; do
  echo "== scenario $scn.scn: a service whose documents live in the Storage Fabric"
  positive "$scn"
  grep -h 'SERVICE OBJECTS DOCS\|PASS DOCS' "$GRID_EVENTS" | tail -2
done
echo "== negative control: service_store_commit.scn storing one copy must FAIL (the only copy goes with the site)"
set +e; GRID_NEGATIVE_CONTROL=single-copy GRID_TIMEOUT=60 "$PKG/bin/grid-emulator" "$PKG/examples/service_store_commit.scn" --quiet > "$WORK/neg3.txt" 2>&1; rc=$?; set -e
[ "$rc" = "1" ] || { tail -20 "$WORK/neg3.txt"; echo "FAIL the storage negative control exited $rc, want 1"; exit 1; }
need "$GRID_EVENTS" 'LOAD WAITING DOCS.P1'
need "$WORK/neg3.txt" 'GRID SCENARIO FAIL'
echo "PASS the storage negative control failed as it must"
# dev11: MU to MU routing through relays (Claude (Opus 5.5); asked by the Queue Fabric chat, REQ-00010093)
echo "== scenario service_relay.scn: a service reached only through relay MUs; the relay in use destroyed"
positive service_relay
grep -h 'AUDIT RELAYS' "$GRID_EVENTS" | tail -1
# dev12: durable service writes behind relays (asked by the Storage chat, REQ-00010145)
echo "== scenario service_store_relay.scn: relay lost between a write's first copy and its admission, client cut off, live site lost"
positive service_store_relay
grep -h 'AUDIT RELAYS\|SERVICE OBJECTS DOCS' "$GRID_EVENTS" | tail -2
#@FULL-END
echo "== unit_jobs.rex"
export REXX_PATH="$PKG/carrier/kit:$PKG/src:$P/rexxos_umi_ga_v0.1-dev2.1/rexx:$P/oorexx_xtp_v0.1-dev38/rexx:$P/oorexx_socket_provider/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev13/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev14/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/single_time_service_v0.10.1/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$XLIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_jobs.rex"
echo "== unit_platform.rex: an emulated MI's platform, slot contract 1 over the grid kit's RexxOSPlatform.cls (dev21)"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_platform.rex"
if unshare -rn true >/dev/null 2>&1; then           # a µMI needs a network namespace; without one it must not start
  echo "== unit_umi.rex: the parent MI's UmiHost and a stand-in µMI with no network, by mailbox.abi: runs, deadline, crash, hostile replies (dev24)"
  GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi.rex"
  # dev33: the interpreter's own librxmath.so, beside its librexx as ldd finds it (dev32 guessed ../lib; the Autobuild
  # host's ooRexx keeps its libraries elsewhere)
  export GRID_RXMATH="$(dirname "$(ldd "$(readlink -f "$(command -v "${REXX_BIN:-rexx}")")" | sed -n 's/.*librexx\.so[^ ]* => \([^ ]*\) .*/\1/p' | head -1)")/librxmath.so"
  [ -f "$GRID_RXMATH" ] || { echo "FAIL the interpreter's librxmath.so was not found ($GRID_RXMATH)"; exit 1; }
  echo "librxmath.so: $GRID_RXMATH"
  #@FULL-BEGIN
  echo "== unit_umislots.rex: a µMI generation's provision: an injected library (an ordinary one, under a name found nowhere else), file slots, log slots read from outside after a crash (dev32)"
  GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umislots.rex" "$WORK/umislots"
  #@FULL-END
  # dev34: the µMI's guest as ChatGPT's genuine native ooRexx (rexxos_micro_mi dev37, native commissioning transport v1),
  # no QEMU.  The executable is the published package's, restored into the work folder and checked against its pinned
  # SHA-256 by UmiNativeHost; without the package this is a FAIL, never a quiet return to the stand-in.
  echo "== unit_umi_native.rex: UmiNativeHost and ChatGPT's native µMI guest (dev37 transport v1): runs, Rexx errors, deadline, slots, a pool of six, hostile children (dev34)"
  NZ="${GRID_UMI_NATIVE_GZ:-$P/rexxos_micro_mi_v0.1-dev39/commissioning/emulator/native-emulator.elf.gz}"
  [ -f "$NZ" ] || { echo "FAIL needs packages/rexxos_micro_mi_v0.1-dev39 (the native µMI guest): $NZ"; exit 1; }
  mkdir -p "$WORK/native"; gzip -dc "$NZ" > "$WORK/native/native-emulator.elf"; chmod 755 "$WORK/native/native-emulator.elf"
  export GRID_UMI_NATIVE="$WORK/native/native-emulator.elf"
  echo "native guest: $(sha256sum "$GRID_UMI_NATIVE" | cut -c1-64)"
  GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_native.rex" "$WORK/umin"
  #@FULL-BEGIN
  echo "== scenario umi_native.scn with GRID_UMI_GUEST=native: waves of six on native µMIs, the live killed, the backup's own native pool; a step job (dev34)"
  GRID_UMI_GUEST=native positive umi_native
  #@FULL-END
  # dev35: the µMI as a real QEMU guest per invocation, ChatGPT's genuine native ooRexx in the pinned Standard 16/40
  # bundle, the frame through the DOWN/UP banks (dev38 UMIWIRE1 commissioning layout, flag 0; not production ABI 2).
  # The bundle is a candidate not yet published in the repository: until it is, GRID_UMI_BANK_BUNDLE must name it, and
  # without it this block says SKIP and why.  Both boots run: preload-jump.elf through SeaBIOS, and µMI BIOS 4
  # (the ROM from packages/umi_abi2_witness_v0.1-dev5, pinned) straight from the preloaded template.  TCG, said explicitly.
  # dev44: the guests come from packages/rexxos_umi_guest_bundles (their published files; each RAM template rebuilt by
  # its bin/umi-bundles.rex and proved identical to the pin the parent holds), with the frozen baseline's qemu-umi from
  # the same package, wherever GRID_UMI_*_BUNDLE or GRID_UMI_QEMU is not given.  The SeaBIOS (-kernel) boot needs a
  # QEMU with firmware (qemu-umi has none, by design): the system's, or GRID_UMI_QEMU when given; without one that boot
  # alone is SKIPped.  So Autobuild runs every µMI test, where dev35 to dev43 SKIPped them.
  SYSQ=""; command -v qemu-system-x86_64 >/dev/null 2>&1 && SYSQ="$(readlink -f "$(command -v qemu-system-x86_64)")"
  KQ="${GRID_UMI_QEMU:-$SYSQ}"
  UB=""
  for v in 10; do if [ -d "$P/rexxos_umi_guest_bundles_v0.1-dev$v" ]; then UB="$P/rexxos_umi_guest_bundles_v0.1-dev$v"; break; fi; done
  if [ -n "$UB" ]; then
    echo "== µMI guests from $(basename "$UB"): templates rebuilt and checked against their pins"
    "${REXX_BIN:-rexx}" "$UB/bin/umi-bundles.rex" "$WORK/bundles"
    export GRID_UMI_BANK_BUNDLE="${GRID_UMI_BANK_BUNDLE:-$WORK/bundles/bank}" GRID_UMI_JAVA_BUNDLE="${GRID_UMI_JAVA_BUNDLE:-$WORK/bundles/java}"
    export GRID_UMI_PYTHON_BUNDLE="${GRID_UMI_PYTHON_BUNDLE:-$WORK/bundles/python}" GRID_UMI_RUST_BUNDLE="${GRID_UMI_RUST_BUNDLE:-$WORK/bundles/rust}"
    export GRID_UMI_GA_BUNDLE="${GRID_UMI_GA_BUNDLE:-$WORK/bundles/ga}" GRID_UMI_CREXX_BUNDLE="${GRID_UMI_CREXX_BUNDLE:-$WORK/bundles/crexx}"
    if [ -z "${GRID_UMI_QEMU:-}" ] && [ -x "$UB/qemu-umi/qemu-umi" ]; then export GRID_UMI_QEMU="$UB/qemu-umi/qemu-umi"; fi
  fi
  RQ="${GRID_UMI_QEMU:-$SYSQ}"
  BB="${GRID_UMI_BANK_BUNDLE:-$P/rexxos_micro_mi_v0.1-dev39/bank-bundle}"
  if [ -f "$BB/guest-ram-preloaded.bin" ] && [ -n "$RQ" ]; then
    export GRID_UMI_BANK_BUNDLE="$BB"
    BQ="$RQ"
    ROM="${GRID_UMI_BIOS:-$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin}"
    echo "µMI QEMU: $BQ ($(sha256sum "$BQ" | cut -c1-16)); SeaBIOS boot QEMU: ${KQ:-none}"
    #@FULL-BEGIN
    if [ -n "$KQ" ]; then
    echo "== unit_umi_bank.rex: each invocation a real QEMU guest (TCG, preload-jump.elf through the firmware), the frame through DOWN/UP; a pool of six; hostile guests (dev35)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$KQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=kernel GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_bank.rex" "$WORK/umib-kernel"
    else
    echo "SKIP unit_umi_bank.rex under SeaBIOS (-kernel): no QEMU with firmware here; the BIOS 4 run below covers the bank transport"
    fi
    #@FULL-END
    echo "== unit_umi_bank.rex under µMI BIOS 4: no SeaBIOS, no -kernel (dev35)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_bank.rex" "$WORK/umib-rom"
    echo "== unit_umi_big.rex: 14 MiB down and up in one frame, messages of 32 MiB (dev70)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_big.rex" "$WORK/umib-big"
    # dev66: the guest's heap size and injected native libraries (UmiProfile.cls), on the published guest (dev67:
    # ChatGPT's dev38, which reads the configuration record); the library is packages/oorexx_umi_crypto_v0.1-dev1
    UC="$P/oorexx_umi_crypto_v0.1-dev1/lib/umicrypto.so"
    if [ -f "$UC" ]; then
      echo "== unit_umi_profile.rex: a guest's heap from 16 to 192 MiB; native SHA-256 and Ed25519 in the guest from an injected library; what is refused, by name (dev66)"
      mkdir -p "$WORK/badlib"; BL=(); if command -v gcc >/dev/null 2>&1 && sh "$PKG/tests/fixtures/bad_libraries/make.sh" "$WORK/badlib"; then BL=(BAD_IMPORT="$WORK/badlib/import.so" BAD_CTOR="$WORK/badlib/ctor.so" BAD_NOPKG="$WORK/badlib/nopkg.so"); fi
      SL=""; for f in /usr/lib64/libcrypto.so.3 /usr/lib/x86_64-linux-gnu/libcrypto.so.3 /lib64/libcrypto.so.3; do if [ -f "$f" ]; then SL="$f"; break; fi; done; if [ -n "$SL" ]; then BL+=(BAD_STOCK="$SL"); else echo "NOTE no stock libcrypto.so.3 found here: that refusal is not tested"; fi
      # what the openssl program signs with the test key 07 x 32, over "a message"
      ED="$(printf 'MC4CAQAwBQYDK2VwBCIEIAcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcHBwcH' > "$WORK/k64"; { echo '-----BEGIN PRIVATE KEY-----'; cat "$WORK/k64"; echo; echo '-----END PRIVATE KEY-----'; } > "$WORK/k.pem"; printf 'a message' > "$WORK/msg"; openssl pkeyutl -sign -inkey "$WORK/k.pem" -rawin -in "$WORK/msg" 2>/dev/null | od -An -tx1 | tr -d ' \n' || true)"
      env "${BL[@]}" ED_WANT="$ED" GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_profile.rex" "$WORK/umiprofile" "$UC"
      #@FULL-BEGIN
      if [ -n "$KQ" ]; then echo "== unit_umi_profile.rex under a PC firmware (dev68)"
      env "${BL[@]}" ED_WANT="$ED" GRID_UMI_GUEST=bank GRID_UMI_QEMU="$KQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=kernel GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_profile.rex" "$WORK/umiprofile-kernel" "$UC"
      fi
      #@FULL-END
    else
      echo "SKIP unit_umi_profile.rex: packages/oorexx_umi_crypto_v0.1-dev1 is not in this repository"
    fi
    #@FULL-BEGIN
    echo "== scenario umi_bank.scn with GRID_UMI_GUEST=bank (µMI BIOS 4): waves of six real QEMU guests, the live killed, the backup's own guests (dev35)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$ROM" positive umi_bank
    # dev36: two languages under one parent: four ooRexx and four Java µMIs at once (Muse's Java µMI dev14 guest, its
    # template made by Muse's make_template.py; both pinned; dev37: NetRexx's runtime too, when the bundle carries it).  Needs GRID_UMI_JAVA_BUNDLE while it is not published.
    if [ -n "${GRID_UMI_JAVA_BUNDLE:-}" ] && [ -f "$GRID_UMI_JAVA_BUNDLE/guest-ram-preloaded.bin" ]; then
      echo "== unit_umi_mixed.rex: ooRexx, Java (and NetRexx in it) and, with their bundles named, genuine CPython and the Rust witness at once under one parent, the same banks and BIOS (dev36-dev39)"
      GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BOOT=rom GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_mixed.rex" "$WORK/umix"
    else
      echo "SKIP unit_umi_mixed.rex: the Java µMI bundle is not in this repository yet (Muse's dev8); GRID_UMI_JAVA_BUNDLE names it where it exists"
    fi
    #@FULL-END
  else
    echo "SKIP the bank µMI tests: the pinned Standard 16/40 bundle is not in this repository yet (ChatGPT's dev38 candidate), or no QEMU here; GRID_UMI_BANK_BUNDLE names it where it exists"
  fi
  # dev41: the GA µMI (rexxos_umi_ga v0.1-dev1.1, built unchanged from the published package and pinned) as a
  # personality: mailbox ABI 2 banks with ABI 1 envelopes, its outputs against the package's host engine (ga_host, in
  # the bundle), hostile fake guests, a pool of four under UmiJobs.  Needs GRID_UMI_GA_BUNDLE while it is not published.
  #@FULL-BEGIN
  if [ -n "${GRID_UMI_GA_BUNDLE:-}" ] && [ -f "$GRID_UMI_GA_BUNDLE/preload.bin" ] && [ -n "$RQ" ]; then
    BQ="$RQ"
    ROM="${GRID_UMI_BIOS:-$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin}"
    echo "== unit_umi_ga.rex: the GA µMI under the ooRexx parent: ABI 2 banks, ABI 1 envelopes, outputs against the host engine; one resident guest per µMI, frozen between invocations (dev41, dev42)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_ga.rex" "$WORK/umiga"
  else
    echo "SKIP unit_umi_ga.rex: the GA µMI bundle is not in this repository yet; GRID_UMI_GA_BUNDLE names it where it exists"
  fi
  #@FULL-END
  # dev43: the cREXX µMI (Adrian Sutherland's cREXX VM, rxlean, RXBIN 008, unchanged; ChatGPT's guest adapter
  # rexxos_crexx_umi v0.1-dev1, pinned): its eight RXBIN fixtures, refusals, a pool of four.  Needs GRID_UMI_CREXX_BUNDLE.
  #@FULL-BEGIN
  if [ -n "${GRID_UMI_CREXX_BUNDLE:-}" ] && [ -f "$GRID_UMI_CREXX_BUNDLE/guest-ram-preloaded.bin" ] && [ -n "$RQ" ]; then
    BQ="$RQ"
    ROM="${GRID_UMI_BIOS:-$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin}"
    echo "== unit_umi_crexx.rex: the cREXX µMI under the ooRexx parent: RXBIN 008 modules in fresh QEMU guests (dev43)"
    GRID_UMI_GUEST=bank GRID_UMI_QEMU="$BQ" GRID_UMI_ACCEL=tcg GRID_UMI_BIOS="$ROM" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_crexx.rex" "$WORK/umicrexx"
  else
    echo "SKIP unit_umi_crexx.rex: the cREXX µMI bundle is not in this repository yet; GRID_UMI_CREXX_BUNDLE names it where it exists"
  fi
  #@FULL-END
  # dev47: the grid task contract's JSON mode (GRID-PROTOCOL.md draft 1, ChatGPT): the parent's UmiJsonHost against the
  # reference ooRexx worker, against ChatGPT's own Python adapter (when python3 is here), and against hostile workers.
  echo "== unit_umi_json.rex: JSON mode: canonical JSON as Python's, the reference ooRexx worker (umitask, crxstrings, CustomerFile on a pool of four), ChatGPT's grid_stdio.py, end to end with ChatGPT's grid_stdio_v2.py and a real cREXX guest (dev54), hostile workers (dev47)"
  # dev54: with the cREXX bundle and qemu-umi here, its section 3b runs the parent, ChatGPT's draft 2 adapter and a real
  # cREXX guest end to end, through this package's own bank transport
  JX=()
  if [ -n "${GRID_UMI_CREXX_BUNDLE:-}" ] && [ -f "$GRID_UMI_CREXX_BUNDLE/guest-ram-preloaded.bin" ] && [ -n "$RQ" ]; then
    JX=(GRID_UMI_GUEST=bank GRID_UMI_QEMU="$RQ" GRID_UMI_ACCEL=tcg GRID_UMI_BIOS="${GRID_UMI_BIOS:-$P/umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin}")
  fi
  env "${JX[@]}" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$PKG/examples:$PKG/src:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_json.rex" "$WORK/umijson"
  # dev55: Adrian Sutherland's three-Rexx exercise, the grid side: JSON workers of several kinds in one pool, steps
  # naming their kind, a late reply retried on another Rexx and counted once.  With CREXX_HOME (a cREXX package, e.g.
  # the dev snapshot) the second kind computes in cREXX; without it, a second ooRexx worker, and the test says so.
  echo "== unit_umi_rexxes.rex: workers of several kinds (ooRexx, cREXX with CREXX_HOME), steps naming their kind, a late reply retried on another Rexx and counted once (dev55); a real cREXX µMI guest as a kind (dev65)"
  # dev65: with the cREXX bundle, qemu-umi and ChatGPT's rexxos_crexx_umi v0.1-dev10 here, a real cREXX µMI guest is a
  # kind too: CustomerFile blocks computed in fresh QEMU guests under BIOS 4 by ChatGPT's compiled procedure
  env "${JX[@]}" GRID_CREXX_UMI_PKG="$P/rexxos_crexx_umi_v0.1-dev10" GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$PKG/examples:$PKG/src:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umi_rexxes.rex" "$WORK/umirexxes" 2>"$WORK/umirexxes.err"
  #@FULL-BEGIN
  echo "== unit_umijobs.rex: Tom Dyer's µMI jobs as he wrote them, on a pool of six µMIs; a µMI killed mid-run; a chunk that never ends; a chunk that raises (dev27)"
  mkdir -p "$WORK/umijobs"; GRID_REXX="$(command -v "${REXX_BIN:-rexx}")" REXX_PATH="$PKG/bin:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_umijobs.rex" "$WORK/umijobs" 2>"$WORK/umijobs.err"
  echo "== scenario umi_waves.scn: a job's steps in waves over a µMI pool, each wave one RTO step; live killed, backup carries on; a failing wave rolled back first (dev27)"
  positive umi_waves
  echo "== scenario umi.scn: step jobs in each MI's µMI; a live killed; a job that kills its own µMI, three times, is a JOB ERROR and nothing else stops (dev25)"
  positive umi
  echo "== scenario umi_processes.scn: the same with one OS process per MI; no µMI outlives its MI (dev25)"
  positive umi_processes
  # dev56: this run's guests (their roots are under WORK since dev15; the old pattern, /tmp/grid-emu-roots, matched
  # nothing, so the check could not fail)
  # A guest whose MI process is gone exits at its next parent check (about once a second while idle; after its job
  # when busy: bin/umi-guest.rex): the first real run of this check found two such guests a moment after umi_processes
  # ended, gone within 3 s.  So: every guest of this run gone within 10 s of the scenario's end, and how long it took.
  gw=0; left=$(mine "[u]mi-guest.rex" | wc -l)
  while [ "$left" != "0" ] && [ "$gw" -lt 100 ]; do sleep 0.1; gw=$((gw+1)); left=$(mine "[u]mi-guest.rex" | wc -l); done
  [ "$left" = "0" ] && echo "PASS no µMI guest outlived its MI by more than its parent check (all of this run's gone $((gw/10)).$((gw%10)) s after the scenario)" || { echo "FAIL $left µMI guests of this run still alive 10 s after their MIs"; exit 1; }
  echo "== scenario umi_provision.scn: a job needing an injected library (librxmath.so as libumimath.so) in each MI's µMI; the live killed, the backup provisioned the same; the reference in the runner's own µMI (dev32)"
  PV="$WORK/provision"; mkdir -p "$PV"
  cp "$PKG/examples/umi_provision.scn" "$PKG/examples/RootSum.cls" "$PKG/examples/step_ok.csv" "$PV/"
  cp "$GRID_RXMATH" "$PV/libumimath.so"
  echo "lib umimath libumimath.so $(sha256sum "$PV/libumimath.so" | cut -c1-64)" > "$PV/umi_provision.txt"
  set +e; (cd "$PV" && timeout 300 "$PKG/bin/grid-emulator" umi_provision.scn) > "$WORK/umi_provision.txt" 2>&1; rc=$?; set -e
  grep -q "GRID SCENARIO PASS" "$WORK/umi_provision.txt" && [ $rc -eq 0 ] && echo "PASS umi_provision.scn: the job ran only where umimath was injected, live and backup" || { echo "FAIL umi_provision.scn (rc $rc)"; grep -E "EXPECT.*FAILED|RUNNER ERROR|JOB ERROR" "$WORK/umi_provision.txt" | head -5; exit 1; }
  echo "== negative control: umi_provision.scn with a SHA-256 that is not the library's must stop before anything runs (dev32)"
  echo "lib umimath libumimath.so $(printf '0%.0s' $(seq 64))" > "$PV/umi_provision.txt"
  set +e; (cd "$PV" && timeout 120 "$PKG/bin/grid-emulator" umi_provision.scn) > "$WORK/umi_provision_neg.txt" 2>&1; rc=$?; set -e
  grep -q "does not match its SHA-256; not injected" "$WORK/umi_provision_neg.txt" && [ $rc -eq 2 ] && echo "PASS a library that is not its SHA-256 is never injected: the run stopped (rc 2)" || { echo "FAIL the provision negative control (rc $rc)"; tail -3 "$WORK/umi_provision_neg.txt"; exit 1; }
  echo "== scenario umi_durable.scn: a run(sf) job in a µMI; its µMI killed at call 60, the live MI at call 140; every file once (dev30)"
  positive umi_durable
  echo "== scenario once_held.scn: the HELD rule: the live killed after a ONCE effect was sent, before done; HELD; the operator says DONE (dev30)"
  positive once_held
  echo "== scenario once_notdone.scn: killed after the intent, before the send; HELD; the operator says NOTDONE; sent once (dev30)"
  positive once_notdone
  echo "== scenario once_check.scn: the outside service answers CHECK; resolved without an operator (dev30)"
  positive once_check
  echo "== scenario once_commit.scn: killed between ACK and COMMIT: the backup sends it once, the dead MI nothing (dev30)"
  positive once_commit
  echo "== scenario once_held_processes.scn: once_held with one OS process per MI (dev30)"
  positive once_held_processes
  #@FULL-END
  echo "== negative control: once_held.scn with GRID_NEGATIVE_CONTROL=redo-once must FAIL: the bank gets batch 2 twice (dev30)"
  set +e; GRID_NEGATIVE_CONTROL=redo-once "$PKG/bin/grid-emulator" "$PKG/examples/once_held.scn" > "$WORK/once_neg.txt" 2>&1; rc=$?; set -e
  grep -q 'received twice: 1  J1.P1#12' "$WORK/once_neg.txt" && [ $rc -ne 0 ] && echo "PASS the ONCE negative control failed as it must: batch 2 reached the bank twice" || { echo "FAIL the ONCE negative control (rc $rc)"; grep -E "AUDIT OUTSIDE|REDO" "$WORK/once_neg.txt" | head -3; exit 1; }
  #@FULL-BEGIN
  echo "== scenario zombie.scn: the live stopped before a ONCE, its backup takes over and sends; the old live wakes, asks its old backup for a lease, is refused (dev31)"
  positive zombie
  echo "== scenario zombie_processes.scn: the same with SIGSTOP and SIGCONT on an MI process (dev31)"
  positive zombie_processes
  echo "== scenario zombie_leased.scn: stopped after its last check, lease in hand: the bank refuses the older epoch (FENCE) (dev31)"
  positive zombie_leased
  echo "== negative control: zombie.scn with GRID_NEGATIVE_CONTROL=no-lease must FAIL: the bank gets batch 2 twice (dev31)"
  set +e; GRID_NEGATIVE_CONTROL=no-lease "$PKG/bin/grid-emulator" "$PKG/examples/zombie.scn" > "$WORK/zombie_neg.txt" 2>&1; rc=$?; set -e
  grep -q 'received twice: 1  J1.P1#12' "$WORK/zombie_neg.txt" && [ $rc -ne 0 ] && echo "PASS the lease negative control failed as it must" || { echo "FAIL the lease negative control (rc $rc)"; grep -E "AUDIT OUTSIDE" "$WORK/zombie_neg.txt" | head -3; exit 1; }
  echo "== the limit: zombie_leased.scn without FENCE must FAIL: no MI can stop a process stopped after its last check (dev31)"
  cp "$PKG/examples/PayRun.cls" "$WORK/PayRun.cls"   # the scenario names its job class beside itself
  sed 's/^OUTSIDE bank CHECK FENCE$/OUTSIDE bank CHECK/' "$PKG/examples/zombie_leased.scn" > "$WORK/zombie_nofence.scn"
  set +e; timeout 300 "$PKG/bin/grid-emulator" "$WORK/zombie_nofence.scn" > "$WORK/zombie_nofence.txt" 2>&1; rc=$?; set -e
  grep -q 'received twice: 1  J1.P1#12' "$WORK/zombie_nofence.txt" && [ $rc -ne 0 ] && echo "PASS without FENCE the stopped live's late send reaches the bank: FENCE is what closes it" || { echo "FAIL the no-FENCE limit run (rc $rc)"; grep -E "AUDIT OUTSIDE" "$WORK/zombie_nofence.txt" | head -3; exit 1; }
  #@FULL-END
else
  echo "SKIP unit_umi.rex and the µMI scenarios (umi, umi_durable, once_*): this host does not allow network namespaces (environmental); a µMI refuses to start without one"
fi
fi
if [ "${GRID_PART:-all}" != A ]; then
# dev32: part B (GRID_PART=B, a test of its own in integration.json): the second half of the suite
# the unit tests' paths, set in part A, are set here when part B runs alone (dev33)
if [ "${GRID_PART:-all}" = B ]; then
  export REXX_PATH="$PKG/carrier/kit:$PKG/src:$P/rexxos_umi_ga_v0.1-dev2.1/rexx:$P/oorexx_xtp_v0.1-dev38/rexx:$P/oorexx_socket_provider/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev13/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev14/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/single_time_service_v0.10.1/src${REXX_PATH:+:$REXX_PATH}"
  export LD_LIBRARY_PATH="$XLIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
#@FULL-BEGIN
echo "== stream.scn with GRID_QF_CARRIER=stream: ChatGPT's queue.transport.stream carries the job strict.scn refuses, whole; a live MI killed (dev28)"
set +e; GRID_QF_CARRIER=stream timeout 300 "$PKG/bin/grid-emulator" "$PKG/examples/stream.scn" > "$WORK/stream.txt" 2>&1; rc=$?; set -e
grep -q "GRID SCENARIO PASS" "$WORK/stream.txt" && [ $rc -eq 0 ] && echo "PASS stream.scn: a 127 KB hand-off sent whole over queue.transport.stream, takeover and all" || { echo "FAIL stream.scn (rc $rc)"; grep -E "EXPECT.*FAILED|TRANSPORT EXCEPTION|TOO BIG" "$WORK/stream.txt" | head -5; exit 1; }
echo "== stream.scn with GRID_QF_CARRIER=qgraph2: ChatGPT's queue.transport.qgraph2 (binary object graph on the wire) carries the same run (dev29)"
set +e; GRID_QF_CARRIER=qgraph2 timeout 300 "$PKG/bin/grid-emulator" "$PKG/examples/stream.scn" > "$WORK/qgraph2.txt" 2>&1; rc=$?; set -e
grep -q "GRID SCENARIO PASS" "$WORK/qgraph2.txt" && [ $rc -eq 0 ] && echo "PASS stream.scn over queue.transport.qgraph2" || { echo "FAIL stream.scn over qgraph2 (rc $rc)"; grep -E "EXPECT.*FAILED|TRANSPORT EXCEPTION|TOO BIG" "$WORK/qgraph2.txt" | head -5; exit 1; }
#@FULL-END
echo "== vendor_check.sh: the files taken from the grid kit are still the kit's (dev23)"
REPO_ROOT="$REPO_ROOT" bash "$PKG/tests/vendor_check.sh"
#@FULL-BEGIN
echo "== negative control: names_bad.scn, an MI name that is not a unit name, must stop at once (dev23)"
set +e; timeout 60 "$PKG/bin/grid-emulator" "$PKG/examples/names_bad.scn" > "$WORK/names_bad.txt" 2>&1; rc=$?; set -e
grep -q "MI name 7up is not a unit name" "$WORK/names_bad.txt" && [ $rc -ne 0 ] && [ $rc -ne 124 ] && echo "PASS names_bad.scn stopped at once (rc $rc)" || { echo "FAIL names_bad.scn did not stop at once (rc $rc)"; tail -5 "$WORK/names_bad.txt"; exit 1; }
echo "== unit_xtpqf.sh: two tasks carry Queue Fabric to each other over XTP sessions on UDP, both ways at once; a wrong key refused (dev22; dev26: the grid kit's receiver)"
bash "$PKG/tests/unit_xtpqf.sh"
echo "== unit_qfsize.rex: what the genuine grid's sender refuses (XTP_FRAME_TOO_LARGE), the emulator refuses and says; pieces only when not strict (dev26); bad pieces refused, the receiver keeps going (dev51)"
mkdir -p "$WORK/qfsize"; "${REXX_BIN:-rexx}" "$PKG/tests/unit_qfsize.rex" "$WORK/qfsize" 2>"$WORK/qfsize.err"
echo "== strict.scn with GRID_QF_STRICT=1: a job handed over in one message too big for the genuine grid is refused and never runs (dev26)"
set +e; GRID_QF_STRICT=1 timeout 200 "$PKG/bin/grid-emulator" "$PKG/examples/strict.scn" > "$WORK/strict.txt" 2>&1; rc=$?; set -e
grep -q "GRID_QF_STRICT=1, so it is not sent" "$WORK/strict.txt" && grep -q "refused here: 1;" "$WORK/strict.txt" && grep -q "FAIL C did not finish" "$WORK/strict.txt" && [ $rc -eq 1 ] \
  && echo "PASS strict.scn: refused at the sender, said once, C never ran (rc $rc)" || { echo "FAIL strict.scn (rc $rc)"; grep -E "QF TOO BIG|AUDIT CARRIER|FAIL" "$WORK/strict.txt" | head -5; exit 1; }
echo "== resolver_stress.rex: eight threads constructing .InetAddress at once, with the dev8 lock (must pass)"
"${REXX_BIN:-rexx}" "$PKG/tests/resolver_stress.rex" 8 3000 serial
echo "== the same without the lock: an ooRexx defect, reported, not counted (a crash here is the defect)"
set +e; "${REXX_BIN:-rexx}" "$PKG/tests/resolver_stress.rex" 8 3000 > "$WORK/unser.txt" 2>&1; rc=$?; set -e
if [ "$rc" -ge 128 ]; then echo "DEFECT REPRODUCED: unserialized .InetAddress crashed on signal $((rc-128))"; else echo "defect not reproduced this run (exit $rc)"; fi
echo "== unit_route.rex: residency at relay MUs, rerouting round a cut link and a bulldozed relay, order kept"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_route.rex"
echo "== unit_publish.rex: a .LIVE service at the same epoch cannot change holder"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_publish.rex"
echo "== unit_clock.rex: the grid clock as a Single Time Service clock source, REAL and VIRTUAL (dev13)"
"${REXX_BIN:-rexx}" "$PKG/tests/unit_clock.rex"
echo "== virtual_replay.sh: virtual time, deterministic runs, an input journal, replay, a replay killed part-way (dev13)"
bash "$PKG/tests/virtual_replay.sh"
echo "== unit_lpar.rex: a gated inner grid, a takeover from its journal, a negative control (dev14)"
GRID_PKG="$PKG" GRID_WORK="$WORK" REXX_PATH="$PKG/examples:$REXX_PATH" "${REXX_BIN:-rexx}" "$PKG/tests/unit_lpar.rex"
echo "== scenario lpar.scn: the grid emulator as a resident service of the grid emulator, two outer takeovers (dev14)"
positive lpar
grep -h 'RECOVERED LPAR\|SERVICE LPAR:' "$GRID_EVENTS" | tail -3
echo "== scenario stale_backup.scn: a replaced backup never takes over; an intent out to a lost backup is sent again (dev14)"
positive stale_backup
echo "== scenario stale_service.scn: the same for a resident service; a trap's FREEZE thaws itself (dev14)"
positive stale_service
#@FULL-END
echo "== scenario partition.scn: live in the minority, backup in the majority; quorum by MU, the table split (dev15)"
positive partition
#@FULL-BEGIN
echo "== scenario partition_minority.scn: live and backup both in the minority: nobody takes over (dev15)"
positive partition_minority
#@FULL-END
echo "== negative control: partition.scn with quorum off must FAIL with SPLIT BRAIN (dev15)"
set +e; GRID_NEGATIVE_CONTROL=no-quorum "$PKG/bin/grid-emulator" "$PKG/examples/partition.scn" --quiet > "$WORK/nq.txt" 2>&1; rc=$?; set -e
grep -h 'SPLIT BRAIN\|AUDIT SPLIT' "$GRID_EVENTS" | tail -2
[ "$rc" = "1" ] && grep -q 'FAIL split brain' "$GRID_EVENTS" || { tail -20 "$WORK/nq.txt"; echo "FAIL the no-quorum control did not fail by split brain (exit $rc)"; exit 1; }
echo "PASS the no-quorum control failed by split brain, as it must"
#@FULL-BEGIN
echo "== scenario witness.scn: two sites and a witness MU: a takeover during the outage (dev16)"
positive witness
echo "== negative control: witness.scn without its witness takes over only after London is rebuilt (dev16)"
set +e; GRID_EVENTS="$WORK/nw.log" GRID_NEGATIVE_CONTROL=no-witness "$PKG/bin/grid-emulator" "$PKG/examples/witness.scn" --quiet > "$WORK/nw.txt" 2>&1; set -e
grep -h 'in a minority\|LIVE GONE' "$WORK/nw.log" | tail -2 | cut -c1-160
# dev58: the takeover after the rebuild has two lawful paths.  MI2 sees the quorum back and, on the same beat or a
# later one, MI1's new incarnation (LIVE GONE); or, on a slow host, the quorum comes back on a beat before MI1's
# first heartbeat, MI1 is still down, and MI2 takes over as for any dead live (Autobuild dev57, part B: no LIVE GONE
# line).  What the control proves is the order: refused in the minority, no takeover before REVIVE SITE, one after it.
nwm=$(grep -n 'MI2 .*NOT PROMOTED J1.P1: the live MI1 is down, but this MI is in a minority' "$WORK/nw.log" | head -1 | cut -d: -f1)
nwr=$(grep -n 'REVIVE SITE uk-london' "$WORK/nw.log" | head -1 | cut -d: -f1)
nwp=$(grep -n 'MI2 .* PROMOTED: now RUNNING J1.P1' "$WORK/nw.log" | head -1 | cut -d: -f1)
if [ -z "$nwm" ] || [ -z "$nwr" ] || [ -z "$nwp" ] || [ "$nwm" -gt "$nwr" ] || [ "$nwp" -lt "$nwr" ]; then
  tail -20 "$WORK/nw.txt"; echo "FAIL without a witness the minority took over, or never did (minority line ${nwm:-none}, revive ${nwr:-none}, promoted ${nwp:-none})"; exit 1
fi
if grep -q 'LIVE GONE J1.P1' "$WORK/nw.log"; then nwhow="the empty new incarnation seen (LIVE GONE)"; else nwhow="the quorum back before MI1's first heartbeat"; fi
echo "PASS without a witness: no takeover in the minority; taken over after the rebuild, by $nwhow"
#@FULL-END
#@FULL-BEGIN
echo "== scenario mishell.scn: NewShell as a service in every MI: proposals checked, run under each MI's own policy, a plan (dev18)"
positive mishell
echo "== scenario nshplan.scn: NewShell plans as a resident service: a SAFE step re-run after a site loss, a ONCE step"
echo "   answered from the journal, a ONCE step UNCERTAIN and the plan HELD until resolved (dev19)"
positive nshplan
grep -h 'PASS NSHPLANS' "$GRID_EVENTS" | tail -1
echo "== negative control: nshplan.scn with the UNCERTAIN rule off must FAIL (security is told twice) (dev19)"
set +e; GRID_NEGATIVE_CONTROL=redo-uncertain "$PKG/bin/grid-emulator" "$PKG/examples/nshplan.scn" --quiet > "$WORK/neg_nshplan.txt" 2>&1; rc=$?; set -e
[ "$rc" = "1" ] || { tail -20 "$WORK/neg_nshplan.txt"; echo "FAIL the nshplan negative control exited $rc, want 1"; exit 1; }
need "$GRID_EVENTS" 'external effect r9/security happened 2 times'
need "$WORK/neg_nshplan.txt" 'GRID SCENARIO FAIL'
echo "PASS the nshplan negative control failed as it must"
echo "== scenario fvey.scn: material coded FVEY: lawful in the UK and the US, never the EU; both UK sites lost (dev20)"
positive fvey
grep -h 'PASS FVEYDOCS\|AUDIT RELAYS' "$GRID_EVENTS" | tail -2
echo "== negative control: fvey.scn with routing that ignores labels must FAIL the relay audit (an FVEY frame through Frankfurt) (dev20)"
set +e; GRID_NEGATIVE_CONTROL=route-any-label "$PKG/bin/grid-emulator" "$PKG/examples/fvey.scn" --quiet > "$WORK/neg_fvey.txt" 2>&1; rc=$?; set -e
[ "$rc" = "1" ] || { tail -20 "$WORK/neg_fvey.txt"; echo "FAIL the fvey negative control exited $rc, want 1"; exit 1; }
need "$GRID_EVENTS" 'MU-FRA='
need "$GRID_EVENTS" 'FAIL relay residency'
need "$WORK/neg_fvey.txt" 'GRID SCENARIO FAIL'
echo "PASS the fvey negative control failed as it must"
echo "== scenario platform_refused.scn: an MI declaring slot contract 2 is refused by its MU, the job runs on the rest (dev21)"
GRID_EMU_PLATFORM_SLOTS=MI2=2 positive platform_refused
echo "== attach.sh: a NewShell attached from outside: keys, roles, NSHRUN in an MI (dev18), CALL across a bulldozer, a new session, EVENTS (dev17)"
GRID_EVENTS="$WORK/attach.log" bash "$PKG/tests/attach.sh"
#@FULL-END
echo "== (dev2 sections follow: process mode)"
echo "== scenario processes.scn: one OS process per MI, Queue Fabric MI to MU"
# dev8: process-mode drivers run under gdb where it is installed, so a crash prints every thread's stack
if command -v gdb >/dev/null 2>&1; then export GRID_GDB=1; echo "(the driver runs under gdb: a crash prints its stacks)"; fi
positive processes
#@FULL-BEGIN
# dev50: an MI started by a runner in place of rexx mi-process.rex (the spawn hook for the cREXX MI, REQ-00012361); the
# runner here is mi-process.rex itself, through the hook; then a runner named with no command is refused at once
echo "== scenario runner.scn: MI3 and MI4 started by GRID_MI_RUNNER_SHIM; MI4 killed, then on REVIVE started again through it (dev50, dev52)"
GRID_MI_RUNNER_SHIM="'$(command -v "${REXX_BIN:-rexx}")' '$PKG/bin/mi-process.rex'" positive runner
sed 's/runner=shim/runner=nosuch/' "$PKG/examples/runner.scn" > "$WORK/runner_nosuch.scn"
set +e; "$PKG/bin/grid-emulator" "$WORK/runner_nosuch.scn" --quiet > "$WORK/runner_nosuch.txt" 2>&1; rc=$?; set -e
if [ "$rc" = 0 ] || ! grep -q "names runner nosuch, and GRID_MI_RUNNER_NOSUCH holds no command" "$WORK/runner_nosuch.txt"; then echo "FAIL a runner with no command was not refused (rc $rc)"; tail -3 "$WORK/runner_nosuch.txt"; exit 1; fi
echo "PASS a runner named with no command is refused before anything starts"
#@FULL-END
# dev58: a carrier per MI: MI1 and MI2 over XTP, MI3 and MI4 over TCP (MI4 through the runner hook), one MU
# forwarding between them; a takeover and a revive across carriers; then an unknown carrier is refused at once
echo "== scenario carriers.scn: MIs on XTP and on TCP in one grid, the MU forwarding between carriers, a takeover and a revive (dev58)"
# dev61: on Queue Fabric v0.9-dev13 (ChatGPT; TCP writes counted from Socket send, REQ-00012785) the TCP leg works on
# every ooRexx here; dev58-dev60 reported it BLOCKED on ooRexx 5.3.0 r0 with Queue Fabric dev8.  No exception now.
set +e; GRID_EVENTS="$WORK/carriers.log" GRID_MI_RUNNER_SHIM="'$(command -v "${REXX_BIN:-rexx}")' '$PKG/bin/mi-process.rex'" "$PKG/bin/grid-emulator" "$PKG/examples/carriers.scn" --quiet > "$WORK/carriers.txt" 2>&1; rc=$?; set -e
grep '^EXPECT' "$WORK/carriers.txt" || true
if [ "$rc" = 0 ] && grep -q '^GRID SCENARIO PASS$' "$WORK/carriers.txt"; then
  echo "PASS carriers.scn: XTP and TCP MIs in one grid, forwarded by the MU"
else
  transport_story "$WORK/carriers.log"; echo "FAIL carriers.scn (exit $rc)"; exit 1
fi
sed 's/MI MI3 MU-NYC carrier=tcp/MI MI3 MU-NYC carrier=pigeon/' "$PKG/examples/carriers.scn" > "$WORK/carriers_bad.scn"
set +e; "$PKG/bin/grid-emulator" "$WORK/carriers_bad.scn" --quiet > "$WORK/carriers_bad.txt" 2>&1; rc=$?; set -e
if [ "$rc" = 0 ] || ! grep -q "carrier=pigeon is not tcp or xtp-udp" "$WORK/carriers_bad.txt"; then echo "FAIL an unknown carrier was not refused (rc $rc)"; tail -3 "$WORK/carriers_bad.txt"; exit 1; fi
echo "PASS an unknown carrier is refused before anything starts"
# dev59: two Rexxes and two carriers in one grid.  The cREXX MI (rexxos_crexx_mi v0.1-dev2, the cREXX MI chat's,
# built by its own build.sh, unchanged) on XTP backs up an ooRexx MI on TCP, takes over, and is taken over from.
# Needs that package, the cREXX develop snapshot it pins (~/Downloads, or CREXX_SNAPSHOT_ZIP), gcc, g++ and
# libcrypto headers, and user namespaces (noshell): without them, SKIP (environmental).  dev61: no BLOCKED case.
CMI="$P/rexxos_crexx_mi_v0.1-dev2"
CZIP="${CREXX_SNAPSHOT_ZIP:-$HOME/Downloads/CREXX-dev-snapshot-linux-x64.zip}"
echo "== scenario rexxes_carriers.scn: ooRexx MIs on XTP and TCP and the cREXX MI on XTP in one grid; takeovers both ways across carriers (dev59)"
hostload
if [ ! -x "$CMI/build.sh" ]; then echo "SKIP rexxes_carriers.scn: packages/rexxos_crexx_mi_v0.1-dev2 is not in this repository"
elif [ ! -f "$CZIP" ]; then echo "SKIP rexxes_carriers.scn: no cREXX develop snapshot at $CZIP (environmental)"
elif ! unshare -rm true >/dev/null 2>&1; then echo "SKIP rexxes_carriers.scn: this host does not allow user namespaces (environmental)"
else
  set +e; CREXX_SNAPSHOT_ZIP="$CZIP" bash "$CMI/build.sh" "$WORK/crexx-mi" "$(dirname "$XLIB")" > "$WORK/crexx-mi-build.log" 2>&1; rc=$?; set -e
  if [ "$rc" != 0 ]; then tail -20 "$WORK/crexx-mi-build.log"; echo "FAIL the cREXX MI did not build (exit $rc)"; exit 1; fi
  export GRID_MI_RUNNER_CREXX="$(cat "$WORK/crexx-mi/runner.txt")"
  echo "cREXX MI runner: $(echo "$GRID_MI_RUNNER_CREXX" | cut -c1-120)..."
  set +e; GRID_EVENTS="$WORK/rexxes.log" "$PKG/bin/grid-emulator" "$PKG/examples/rexxes_carriers.scn" --quiet > "$WORK/rexxes.txt" 2>&1; rc=$?; set -e
  grep '^EXPECT' "$WORK/rexxes.txt" || true
  grep -h 'KILL MI\|PROMOTED' "$WORK/rexxes.log" | cut -c1-160 || true
  if [ "$rc" = 0 ] && grep -q '^GRID SCENARIO PASS$' "$WORK/rexxes.txt"; then
    echo "PASS rexxes_carriers.scn: the cREXX MI on XTP took over from an ooRexx MI on TCP, and was taken over from"
  else
    transport_story "$WORK/rexxes.log"; echo "FAIL rexxes_carriers.scn (exit $rc)"; exit 1
  fi
  unset GRID_MI_RUNNER_CREXX
fi
#@FULL-BEGIN
echo "== scenario mishell_processes.scn: NewShell as a service in every MI process (dev18)"
positive mishell_processes
echo "== scenario nshplan_processes.scn: NewShell plans as a resident service, one OS process per MI (dev19)"
positive nshplan_processes
echo "== scenario names.scn: MIs called L1, M1, E1 (Full Nelson's names) are MIs: quorum, platform, failover (dev23)"
positive names
echo "== scenario platform.scn: every MI process checks slot contract 1, fills its .local slots, declares its platform (dev21)"
positive platform
echo "== scenario bulldozer_processes.scn: the bulldozer test with OS processes (SIGKILL to every MI at the site)"
positive bulldozer_processes
echo "== scenario service_processes.scn: a resident service with OS processes"
positive service_processes
echo "== scenario service_store_processes.scn: Storage Fabric documents with OS processes"
positive service_store_processes
echo "== scenario noshell.scn: the shell refused at run time inside an MI process"
if unshare -rm sh -c 'mount -t tmpfs none /usr/bin' >/dev/null 2>&1; then
  positive noshell
  echo "== scenario newshell_grid.scn: NewShell in every MI, MIs asking each other, a kill and a revive"
  positive newshell_grid
else
  echo "SKIP noshell.scn and newshell_grid.scn: this host does not allow user namespaces (environmental)"
fi
#@FULL-END
fi
if [ -n "${GRID_GATE_FILTERED:-}" ]; then
  echo "PASS rexxos_grid_emulator v0.1-dev71 gate ($((SECONDS-GRID_T0)) s; the full suite passed on this tree)"
else
  echo "PASS rexxos_grid_emulator v0.1-dev71${GRID_PART:+ part $GRID_PART} ($((SECONDS-GRID_T0)) s)"
  if [ -n "${GRID_FULL_RUN_RECORD:-}" ]; then
    d="$GRID_TREE_DIGEST"
    grep -qx "tree $d" "$GRID_FULL_RUN_RECORD" 2>/dev/null || printf 'tree %s\n' "$d" > "$GRID_FULL_RUN_RECORD"
    printf 'passed %s %s %s s, %s\n' "${GRID_PART:-A+B}" "$(date -u +%Y-%m-%dT%H:%MZ)" "$((SECONDS-GRID_T0))" "$("${REXX_BIN:-rexx}" -v 2>&1 | head -1)" >> "$GRID_FULL_RUN_RECORD"
    [ -z "${GRID_PART:-}" ] && printf 'passed A (with B, above)\npassed B (with A, above)\n' >> "$GRID_FULL_RUN_RECORD"
    echo "recorded in $GRID_FULL_RUN_RECORD"
  fi
fi
