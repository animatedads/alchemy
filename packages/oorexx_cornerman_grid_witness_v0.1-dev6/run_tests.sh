#!/usr/bin/env bash
# oorexx_cornerman_grid_witness v0.1-dev6 tests (GW01-GW48).  Architecture: Tom Dyer.
# Coding: Claude (Opus 5.5) dev1, dev2, dev4-dev6; Claude (Fable 5.2) dev3; Cornerman chat, 10-13 Dec 2026.
# dev4 adds Cornerman v0.1-dev20 as a resident service on the estate's emulator v0.1-dev18 (GW20-GW32).
# Host-only harness, not code in an MI.  Uses, unchanged: the estate's rexxos_grid_emulator v0.1-dev8 (grid chat),
# Memory Fabric's native core (oorexx_memory_fabric_xtp_candidate11/core), oorexx_cornerman v0.1-dev18.
#   REPO_ROOT                 the accepted estate checkout
#   CGW_ALLOW_PROCESS_SKIP=1  only in a sandbox where Queue Fabric sockets cannot work (GW16); never on the host
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
: "${REPO_ROOT:?point REPO_ROOT at the accepted estate checkout}"
P="$REPO_ROOT/packages"
EMU="$P/rexxos_grid_emulator_v0.1-dev8"
CORE="$P/oorexx_memory_fabric_xtp_candidate11/core"
CM="$P/oorexx_cornerman_v0.1-dev18"
REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
NEED="$EMU $CORE $CM alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6
 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev8 oorexx_storage_fabric_v0.1-dev23 alchemy_objects_v0.8
 newshell_llm_v0.1-dev11 oorexx_slam_sleeperhold_v0.3"
for d in $NEED; do case "$d" in /*) t="$d";; *) t="$P/$d";; esac; test -d "$t" || { echo "BLOCKED missing $t"; exit 2; }; done

echo "== GW17: the published sources this test was written against"
test "$(git hash-object "$EMU/bin/grid-emulator.rex")" = "$(cat "$HERE/pins/grid-emulator.rex.git")" || { echo "FAIL GW17 grid-emulator.rex is not dev8 as published"; exit 1; }
test "$(git hash-object "$EMU/src/GridEmulator.cls")" = "$(cat "$HERE/pins/GridEmulator.cls.git")" || { echo "FAIL GW17 GridEmulator.cls is not dev8 as published"; exit 1; }
test "$(git hash-object "$CORE/src/MemoryFabricMemoryBlock.cls")" = 53941941aa5abdcaf656bf8436c68c139c806b97
test "$(git hash-object "$CORE/native/memory_block_connector.cpp")" = 788a68a6315f843792555a8e4beaeb164f2cebec
test "$(git hash-object "$CM/CornermanFronted.cls")" = "$(cat "$HERE/pins/CornermanFronted.cls.git")" || { echo "FAIL GW17 CornermanFronted.cls differs"; exit 1; }
echo "PASS GW17 emulator dev8, Memory Fabric core and Cornerman dev18 as published"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/cm-grid.XXXXXX"); trap 'rm -rf "$WORK"' EXIT
cp -a "$CORE" "$WORK/core"
make -C "$WORK/core/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE" > "$WORK/make.log" 2>&1 || { tail -20 "$WORK/make.log"; echo "FAIL native build"; exit 1; }
# Cornerman's own search path, from its integration.json
CMPATH=$("$REXX_BIN" "$HERE/cm_path.rex" "$REPO_ROOT" "$CM")
case "$CMPATH" in ""|CM_PATH_ERROR*) echo "FAIL cm_path: $CMPATH"; exit 1;; esac
Q="$P/oorexx_queue_fabric_v0.9-dev8/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src"
export REXX_PATH="$HERE:$WORK/core/src:$EMU/src:$EMU/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$Q:$CMPATH${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$WORK/core/build:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export GRID_REXX="$REXX_BIN"
cd "$HERE"

echo "== the process-mode sheet is the witness's sheet"
"$REXX_BIN" cornerman_grid_witness.rex SHEET "$WORK/sheet.txt"
cmp -s "$WORK/sheet.txt" fronted_sheet.txt || { echo "FAIL fronted_sheet.txt is not the witness's sheet"; exit 1; }
echo "PASS sheet"

echo "== SMOKE (GW06)"
"$REXX_BIN" cornerman_grid_witness.rex SMOKE "$WORK/smoke.bag" | tee "$WORK/smoke.log"
grep -F 'PASS witness audit SMOKE' "$WORK/smoke.log" >/dev/null || { echo "FAIL SMOKE"; exit 1; }

echo "== GRID threads mode, Memory Fabric in the path: fronted_grid.scn (GW07, GW08, GW13)"
export GRID_EVENTS="$WORK/grid-events.log"
set +e; "$REXX_BIN" cornerman_grid_witness.rex GRID "$WORK/grid.bag" "$EMU/bin/grid-emulator.rex" "$HERE/fronted_grid.scn" > "$WORK/grid.log" 2>&1; rc=$?; set -e
grep -vF 'committed, mirrored' "$WORK/grid.log" | tail -40
[ "$rc" = "0" ] || { echo "FAIL GRID exit $rc"; exit 1; }
grep -Fx 'GRID SCENARIO PASS' "$WORK/grid.log" >/dev/null
grep -F 'PASS witness audit GRID' "$WORK/grid.log" >/dev/null
echo "== GW09: the promotion follows the scripted KILL, from a committed step of 9 to 31"
awk '/ KILL MI-LON \(by scenario\)/ { killed=1 } /PROMOTED: now RUNNING FR[.]P1 at epoch 2 from committed step / { if (killed && $NF >= 9 && $NF < 32) promoted=1; else bad=1 } END { exit !(killed && promoted && !bad) }' "$GRID_EVENTS" || { echo "FAIL GW09"; exit 1; }
echo "PASS GW09"
echo "== GW10: no raw data in the grid log"
for needle in '@example.co.uk' 'Ailsa' 'Pringle' 'prefers phone' 'CUS-'; do
  if grep -F -- "$needle" "$GRID_EVENTS" >/dev/null; then echo "FAIL GW10 grid log holds row data ($needle)"; exit 1; fi
done
echo "PASS GW10"

# One process-mode scenario.  Answers 0 (passed), 1 (failed) or 2 (cannot run here at all, GW16).
run_processes() { # scenario, log, events
  export GRID_EVENTS="$3"
  prc=0
  REPO_ROOT="$REPO_ROOT" "$EMU/bin/grid-emulator" "$1" > "$2" 2>&1 || prc=$?
  if [ "$prc" = "0" ] && grep -Fx 'GRID SCENARIO PASS' "$2" >/dev/null; then return 0; fi
  if [ "${CGW_ALLOW_PROCESS_SKIP:-0}" = "1" ] && ! grep -F ' ALIVE at ' "$2" >/dev/null && grep -F 'SOCKET_WRITE_FAILED' "$2" >/dev/null; then return 2; fi
  return 1
}

dev3_processes() {   # GW14, GW15, GW18, GW19: answers 0 (passed) or 2 (cannot run here at all, GW16); exits on failure
echo "== GRID process mode, one OS process per MI: fronted_processes.scn (GW14, GW15)"
set +e; run_processes "$HERE/fronted_processes.scn" "$WORK/proc.log" "$WORK/proc-events.log"; st=$?; set -e
grep -vF 'committed, mirrored' "$WORK/proc.log" | tail -45 | cut -c1-220
if [ "$st" = "2" ]; then
  echo "SKIP GW14 GW15 GW18 GW19: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox; see GW16)"
  return 2
fi
[ "$st" = "0" ] || { echo "FAIL process mode"; exit 1; }
awk '/ KILL MI-LON \(by scenario\)/ { killed=1 } /PROMOTED: now RUNNING FR[.]P1 at epoch 2 from committed step / { if (killed && $NF >= 9 && $NF < 32) promoted=1; else bad=1 } END { exit !(killed && promoted && !bad) }' "$WORK/proc-events.log" || { echo "FAIL GW14 promotion"; exit 1; }
for needle in '@example.co.uk' 'Ailsa' 'Pringle' 'prefers phone'; do
  if grep -F -- "$needle" "$WORK/proc-events.log" >/dev/null; then echo "FAIL GW10 process-mode log holds row data ($needle)"; exit 1; fi
done
kib=$(grep -o 'rssKiB=[0-9]*' "$WORK/proc-events.log" | head -1 | cut -d= -f2)
[ -n "$kib" ] || { echo "FAIL GW15 no rssKiB in the NSH answer"; exit 1; }
mb=$(( (kib + 1023) / 1024 ))
echo "MEMORY live MI at step 20, running Cornerman's Fronted step: resident ${mb} MB (${kib} KiB)"
[ "$mb" -lt 112 ] || { echo "FAIL GW15 ${mb} MB is not below 112 MB"; exit 1; }
echo "PASS GW14 GW15"

echo "== footprint map: what an MI resides at with each Cornerman element (GW18, GW19)"
for el in FpBase FpMailSubmit FpMailSmtp FpService; do
  set +e; run_processes "$HERE/footprint_$el.scn" "$WORK/fp-$el.log" "$WORK/fp-$el-events.log"; st=$?; set -e
  if [ "$st" != "0" ]; then
    grep -E 'JOB ERROR|EXPECT FAILED|EXPECT-NOT FAILED|SECURITY|FAIL ' "$WORK/fp-$el.log" | head -8 | cut -c1-220
    echo "FAIL GW18 $el was not measured"; exit 1
  fi
  kib=$(grep -o 'rssKiB=[0-9]*' "$WORK/fp-$el-events.log" | head -1 | cut -d= -f2)
  [ -n "$kib" ] || { echo "FAIL GW18 $el: no rssKiB in the NSH answer"; exit 1; }
  eval "mb_$el=$(( (kib + 1023) / 1024 ))"
  echo "FOOTPRINT $el $(( (kib + 1023) / 1024 )) MB (${kib} KiB)"
done
echo "PASS GW18"
saving=$(( mb_FpMailSmtp - mb_FpMailSubmit ))
echo "FOOTPRINT mail by remote submission saves ${saving} MB in the MI against the SMTP stack in the MI (element over base: submit $(( mb_FpMailSubmit - mb_FpBase )) MB, SMTP stack $(( mb_FpMailSmtp - mb_FpBase )) MB, service $(( mb_FpService - mb_FpBase )) MB)"
[ "$saving" -ge 15 ] || { echo "FAIL GW19 the saving is ${saving} MB, not 15 MB or more"; exit 1; }
[ "$mb_FpMailSubmit" -lt 112 ] || { echo "FAIL GW19 the remote-submission MI is ${mb_FpMailSubmit} MB"; exit 1; }
echo "PASS GW19"
return 0
}
dev3st=0; dev3_processes || dev3st=$?   # in a || list, so the set -e inside the function cannot end the script on 2
echo "PASS GW33 (dev1-dev3, GW01-GW19)"

# ---------------------------------------------------------------------------------------------------------------
# dev4: Cornerman v0.1-dev20 as a resident service of the estate's emulator v0.1-dev18 (GW20-GW32).
EMU18="$P/rexxos_grid_emulator_v0.1-dev18"
CM20="$P/oorexx_cornerman_v0.1-dev20"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
for d in "$EMU18" "$CM20" "$HOLD" "$P/newshell_llm_v0.1-dev13" "$P/single_time_service_v0.10.1" "$P/oorexx_rexxsql_backend_v0.1.1" "$P/oorexx_native_database_backends"; do
  test -d "$d" || { echo "BLOCKED missing $d"; exit 2; }
done
echo "== GW20: the published sources dev4 was written against"
for f in bin/grid-emulator.rex src/GridEmulator.cls src/GridService.cls; do
  n=$(basename "$f")
  test "$(git hash-object "$EMU18/$f")" = "$(cat "$HERE/pins/emu18_$n.git")" || { echo "FAIL GW20 $n is not emulator dev18 as published"; exit 1; }
done
for n in CornermanService.cls SleeperHoldOpinion.cls CornermanFresh.cls; do
  test "$(git hash-object "$CM20/$n")" = "$(cat "$HERE/pins/cm20_$n.git")" || { echo "FAIL GW20 $n is not Cornerman dev20 as published"; exit 1; }
done
echo "PASS GW20 emulator dev18 and Cornerman dev20 as published"
if [ -n "${REXXSQL_LIB:-}" ]; then SQLLIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1), as Cornerman's own tests do"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$WORK/sqllib" > "$WORK/sqllib.log" 2>&1 || { tail -20 "$WORK/sqllib.log"; echo "FAIL librexxsql build"; exit 1; }
  SQLLIB="$WORK/sqllib"
fi
CMPATH20=$("$REXX_BIN" "$HERE/cm_path.rex" "$REPO_ROOT" "$CM20")
case "$CMPATH20" in ""|CM_PATH_ERROR*) echo "FAIL cm_path: $CMPATH20"; exit 1;; esac
export REXX_PATH="$HERE:$CMPATH20:$P/oorexx_logging_v0.7/src"
export LD_LIBRARY_PATH="$SQLLIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXXSQL_LIB="$SQLLIB"
export CGW_HOLD="$HOLD/" CGW_CM="$CM20/" CGW_BRIDGE="$P/oorexx_crypto_v0.8.6/native/openssl_direct.bridge.json"
mkdir "$WORK/scratch"; export CGW_SCRATCH="$WORK/scratch/"
WITH="$CM20/tests/with_crypto.rex"

echo "== GW21: no recovery logic, no shell"
"$REXX_BIN" gw21_check.rex "$HERE/CornermanGridService.cls" "$HERE/CgwWorkspace.cls"
echo "== GW25: the request file is gen_requests.rex's"
"$REXX_BIN" gen_requests.rex "$HOLD/" "$WORK/requests.txt"
cmp -s "$WORK/requests.txt" cornerman_requests.txt || { echo "FAIL GW25 cornerman_requests.txt is not what gen_requests.rex makes"; exit 1; }
echo "== GW22, GW23, GW24: the service outside the grid"
"$REXX_BIN" "$WITH" service_local.rex TAMPER cornerman_requests.txt > "$WORK/tamper.log" 2>&1 || true
grep -F 'PASS GW22' "$WORK/tamper.log" || { tail -5 "$WORK/tamper.log"; echo "FAIL GW22"; exit 1; }
for run in 1 2; do
  "$REXX_BIN" "$WITH" service_local.rex SERVICE cornerman_requests.txt > "$WORK/svc$run.log" 2>&1
  grep -F 'GUARD refused 0' "$WORK/svc$run.log" >/dev/null || { tail -5 "$WORK/svc$run.log"; echo "FAIL GW21 the no-shell guard refused a call"; exit 1; }
  grep '^r[0-9]' "$WORK/svc$run.log" > "$WORK/svc$run.txt"
done
"$REXX_BIN" "$WITH" service_local.rex DIRECT cornerman_requests.txt > "$WORK/direct.log" 2>&1
grep '^r[0-9]' "$WORK/direct.log" > "$WORK/direct.txt"
[ "$(wc -l < "$WORK/svc1.txt")" -eq 36 ] && [ "$(wc -l < "$WORK/direct.txt")" -eq 36 ] || { echo "FAIL GW23 a run did not answer all 36 requests"; exit 1; }
cmp -s "$WORK/svc1.txt" "$WORK/svc2.txt" || { diff "$WORK/svc1.txt" "$WORK/svc2.txt" | head; echo "FAIL GW23 two runs differ"; exit 1; }
echo "PASS GW23 two runs: the same 36 replies and the same state after each"
sed 's/ | state=.*//' "$WORK/svc1.txt" | cmp -s - "$WORK/direct.txt" || { echo "FAIL GW24 the service's replies differ from the plain broker's"; exit 1; }
echo "PASS GW24 every reply equals ShCornermanBroker's over one ordinary store folder"
for want in 'r9 HOLD.CHECK ok=1 code=CHECKED verdict=ESCALATE' 'r14 HOLD.CHECK ok=1 code=CHECKED verdict=ESCALATE' 'r19 HOLD.CHECK ok=1 code=CHECKED verdict=ESCALATE' \
            'r28 HOLD.CHECK ok=1 code=CHECKED verdict=ESCALATE' 'r32 HOLD.CHECK ok=1 code=CHECKED verdict=ESCALATE' \
            'r7 HOLD.CHECK ok=1 code=CHECKED verdict=CONTINUE' 'r11 SLOT.RECALL ok=0 code=NOT_FOUND' 'r12 SLOT.RECALL ok=1 code=RECALLED' \
            'r35 SLOT.RECALL ok=0 code=NOT_FOUND' 'r23 FRESH.RECHECK ok=1 code=CHECKED claims=1 expired=1' 'r10 FRESH.CHECK ok=1 code=CHECKED claims=2 sourced=1 categories=FX,VISA'; do
  grep -F -- "$want" "$WORK/svc1.txt" >/dev/null || { echo "FAIL GW25 missing: $want"; exit 1; }
done
echo "PASS GW25 sessions escalate at round 3; tenants see only their own slots; the expired figure is found"
[ -z "$(ls -A "$WORK/scratch")" ] || { echo "FAIL a scratch folder was left behind"; exit 1; }

echo "== GW26-GW30: threads mode, cornerman_service.scn on emulator dev18"
export GRID_EVENTS="$WORK/svc-events.log"
set +e; REPO_ROOT="$REPO_ROOT" "$EMU18/bin/grid-emulator" "$HERE/cornerman_service.scn" > "$WORK/svc-grid.log" 2>&1; rc=$?; set -e
grep -E 'EXPECT|GRID SCENARIO|SECURITY|SERVICE CORNERMAN|SERVICE OBJECTS' "$WORK/svc-grid.log" | cut -c1-220
[ "$rc" = "0" ] && grep -Fx 'GRID SCENARIO PASS' "$WORK/svc-grid.log" >/dev/null || { echo "FAIL GW26-GW29 exit $rc"; exit 1; }
grep -F 'replies wrong 0, state after a reply wrong 0, UNCERTAIN 0' "$GRID_EVENTS" >/dev/null || { echo "FAIL GW29 acceptance line"; exit 1; }
awk '/PROMOTED: now RUNNING CORNERMAN[.]P1 at epoch 2 from committed step / { s=$NF; if (s >= 4 && s < 9) ok=1; else bad=1 } END { exit !(ok && !bad) }' "$GRID_EVENTS" || { echo "FAIL GW30 the site loss did not fall inside session a1"; exit 1; }
echo "PASS GW26 GW27 GW28 GW29 GW30"
for needle in 'Analyst B' 'independently confirms' 'pound is trading' 'rates.example.test' 'without a visa'; do   # each is in the request payloads
  if grep -F -- "$needle" "$GRID_EVENTS" >/dev/null; then echo "FAIL the grid log holds tenant text ($needle)"; exit 1; fi
done
echo "PASS the grid log holds no tenant text"

echo "== GW31: process mode, cornerman_service_processes.scn"
EMU="$EMU18"
st=0; run_processes "$HERE/cornerman_service_processes.scn" "$WORK/svc-proc.log" "$WORK/svc-proc-events.log" || st=$?
grep -E 'EXPECT|GRID SCENARIO|SERVICE CORNERMAN' "$WORK/svc-proc.log" | cut -c1-220
if [ "$st" = "2" ]; then echo "SKIP GW31: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox)"
elif [ "$st" = "0" ]; then echo "PASS GW31"
else echo "FAIL GW31"; exit 1; fi
dev4st=$st
echo "PASS GW40 (dev1-dev4, GW01-GW33, on the versions those sections pin)"

# ---------------------------------------------------------------------------------------------------------------
# dev5: Cornerman's own US deployment as a resident service on emulator dev20 (GW34-GW39).
EMU20="$P/rexxos_grid_emulator_v0.1-dev20"
CM21="$P/oorexx_cornerman_v0.1-dev21"
for d in "$EMU20" "$CM21" "$P/newshell_llm_v0.1-dev14"; do
  test -d "$d" || { echo "BLOCKED missing $d"; exit 2; }
done
echo "== GW34: the published sources dev5 was written against"
for f in bin/grid-emulator.rex src/GridEmulator.cls src/GridService.cls src/GridLabels.cls; do
  n=$(basename "$f")
  test "$(git hash-object "$EMU20/$f")" = "$(cat "$HERE/pins/emu20_$n.git")" || { echo "FAIL GW34 $n is not emulator dev20 as published"; exit 1; }
done
test "$(git hash-object "$CM21/CornermanService.cls")" = "$(cat "$HERE/pins/cm21_CornermanService.cls.git")" || { echo "FAIL GW34 CornermanService.cls is not Cornerman dev21 as published"; exit 1; }
echo "PASS GW34 emulator dev20 and Cornerman dev21 as published"
CMPATH21=$("$REXX_BIN" "$HERE/cm_path.rex" "$REPO_ROOT" "$CM21")
case "$CMPATH21" in ""|CM_PATH_ERROR*) echo "FAIL cm_path: $CMPATH21"; exit 1;; esac
export REXX_PATH="$HERE:$CMPATH21:$P/oorexx_logging_v0.7/src"
export CGW_CM="$CM21/"
EMU="$EMU20"
grid_threads() {   # scenario, log, events, label of the expectation(s): exits on failure
  export GRID_EVENTS="$3"
  rc=0; REPO_ROOT="$REPO_ROOT" "$EMU20/bin/grid-emulator" "$1" > "$2" 2>&1 || rc=$?
  grep -E 'EXPECT FAILED|GRID SCENARIO|SERVICE CORNERMAN:|SERVICE OBJECTS|AUDIT RELAYS' "$2" "$3" | cut -c1-220 || true
  [ "$rc" = "0" ] && grep -Fx 'GRID SCENARIO PASS' "$2" >/dev/null || { echo "FAIL $4 exit $rc"; exit 1; }
  grep -F 'SERVICE CORNERMAN: 36 requests; replies wrong 0, state after a reply wrong 0, UNCERTAIN 0' "$3" >/dev/null || { echo "FAIL $4 acceptance line"; exit 1; }
}
echo "== GW35: dev4's UK scenario on emulator dev20"
grid_threads "$HERE/cornerman_service.scn" "$WORK/uk20.log" "$WORK/uk20-events.log" GW35
echo "PASS GW35"
echo "== GW36-GW38: Cornerman's US deployment, threads mode"
grid_threads "$HERE/cornerman_service_us.scn" "$WORK/us.log" "$WORK/us-events.log" "GW36-GW38"
grep -E 'AUDIT RELAYS: .*MU-CHI=[0-9]+\(US-RESIDENT\).*frames through an MU unlawful for their label: 0$' "$WORK/us-events.log" >/dev/null || { echo "FAIL GW37 no relayed US-RESIDENT frames, or an unlawful one"; exit 1; }
grep -F 'SERVICE OBJECTS CORNERMAN: 34 objects, each at 2 lawful sites with the right digest: 34' "$WORK/us-events.log" >/dev/null || { echo "FAIL GW37 a service object outside its lawful sites"; exit 1; }
echo "PASS GW36 GW37 GW38"
for needle in 'Analyst B' 'independently confirms' 'pound is trading' 'rates.example.test' 'without a visa'; do
  if grep -F -- "$needle" "$WORK/us-events.log" >/dev/null; then echo "FAIL the US grid log holds tenant text ($needle)"; exit 1; fi
done
echo "== GW39: process mode, cornerman_service_us_processes.scn"
st=0; run_processes "$HERE/cornerman_service_us_processes.scn" "$WORK/us-proc.log" "$WORK/us-proc-events.log" || st=$?
grep -E 'EXPECT|GRID SCENARIO|SERVICE CORNERMAN' "$WORK/us-proc.log" | cut -c1-220 || true
echo "-- GW39 timeline: kills, repair, promotion and loading (process mode)"
grep -hE 'KILL SITE|KILL MI|REVIVE|REPAIR|PROMOTED|LOADED|LOAD WAITING|STORAGE node' "$WORK/us-proc-events.log" "$WORK/us-proc.log" 2>/dev/null | cut -c1-200 | sort -u || true
lw=0; [ -f "$WORK/us-proc-events.log" ] && lw=$(grep -c 'LOAD WAITING' "$WORK/us-proc-events.log" || true)
echo "INFO GW39 LOAD WAITING lines: $lw"
if [ "$st" = "2" ]; then echo "SKIP GW39: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox)"
elif [ "$st" = "0" ]; then echo "PASS GW39"
else echo "FAIL GW39"; exit 1; fi
dev5st=$st
echo "PASS GW48 (dev1-dev5, GW01-GW40, their scenarios and request file unchanged)"

# ---------------------------------------------------------------------------------------------------------------
# dev6: GW32 witnessed.  Cornerman dev22's outside call as a resident service (GW41-GW47).
CM22="$P/oorexx_cornerman_v0.1-dev22"
test -d "$CM22" || { echo "BLOCKED missing $CM22"; exit 2; }
echo "== GW41: the published sources dev6 was written against"
for n in SleeperHoldOpinion.cls CornermanService.cls; do
  test "$(git hash-object "$CM22/$n")" = "$(cat "$HERE/pins/cm22_$n.git")" || { echo "FAIL GW41 $n is not Cornerman dev22 as published"; exit 1; }
done
echo "PASS GW41 Cornerman dev22 as published"
CMPATH22=$("$REXX_BIN" "$HERE/cm_path.rex" "$REPO_ROOT" "$CM22")
case "$CMPATH22" in ""|CM_PATH_ERROR*) echo "FAIL cm_path: $CMPATH22"; exit 1;; esac
export REXX_PATH="$HERE:$CMPATH22:$P/oorexx_logging_v0.7/src"
export CGW_CM="$CM22/"
# scratch test values only (REQ-00011259 B: a production ID key is Tom's decision)
export CGW_IDKEY=5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a
export CGW_TESTKEY=xai-TESTKEY-0123456789abcdef-NOT-REAL
WITH22="$CM22/tests/with_crypto.rex"
echo "== GW43: the request file is gen_opinion_requests.rex's"
"$REXX_BIN" "$WITH22" gen_opinion_requests.rex "$HOLD/" cornerman_requests.txt "$WORK/opinion_requests.txt" > "$WORK/gen6.log" 2>&1 || { tail -5 "$WORK/gen6.log"; echo "FAIL GW43 generator"; exit 1; }
cmp -s "$WORK/opinion_requests.txt" cornerman_requests_opinion.txt || { echo "FAIL GW43 cornerman_requests_opinion.txt is not what gen_opinion_requests.rex makes"; exit 1; }
cmp -s <(grep -v '^#' cornerman_requests.txt) <(grep -v '^#' cornerman_requests_opinion.txt | head -36) || { echo "FAIL GW43 the first 36 requests are not dev4's"; exit 1; }
echo "PASS GW43 46 requests: dev4's 36, then quotes A and B"
echo "== GW42, GW44, GW45: the service outside the grid"
for run in 1 2; do
  "$REXX_BIN" "$WITH22" service_local.rex SERVICE cornerman_requests_opinion.txt > "$WORK/op-svc$run.log" 2>&1
  grep -F 'GUARD refused 0' "$WORK/op-svc$run.log" >/dev/null || { tail -5 "$WORK/op-svc$run.log"; echo "FAIL GW42 a run failed or the no-shell guard refused a call"; exit 1; }
  grep '^r[0-9]' "$WORK/op-svc$run.log" > "$WORK/op-svc$run.txt"
done
"$REXX_BIN" "$WITH22" service_local.rex DIRECT cornerman_requests_opinion.txt > "$WORK/op-direct.log" 2>&1
grep '^r[0-9]' "$WORK/op-direct.log" > "$WORK/op-direct.txt"
[ "$(wc -l < "$WORK/op-svc1.txt")" -eq 46 ] && [ "$(wc -l < "$WORK/op-direct.txt")" -eq 46 ] || { echo "FAIL GW44 a run did not answer all 46 requests"; exit 1; }
cmp -s "$WORK/op-svc1.txt" "$WORK/op-svc2.txt" || { echo "FAIL GW44 two runs differ"; exit 1; }
sed 's/ | state=.*//' "$WORK/op-svc1.txt" | cmp -s - "$WORK/op-direct.txt" || { echo "FAIL GW44 the service's replies differ from the plain broker's"; exit 1; }
echo "PASS GW44 two runs: the same 46 replies and states; every reply equals ShCornermanBroker's (ASYNC, the same ID source)"
# GW42: one effect for each dispatched send, none for any other request; LocalWorld refuses an effect carrying a key
awk 'BEGIN { prev = "0" } { for (i = 1; i <= NF; i++) if ($i ~ /^effects=/) { split($i, a, "="); n = a[2] } ; if (n != prev) print $1, $2, n; prev = n }' "$WORK/op-svc1.txt" > "$WORK/op-effects.txt"
[ "$(cat "$WORK/op-effects.txt" | tr '\n' ' ')" = "r39 OPINION.SEND 1 r44 OPINION.SEND 2 " ] || { cat "$WORK/op-effects.txt"; echo "FAIL GW42 effects other than one per dispatched send"; exit 1; }
for want in 'r39 OPINION.SEND ok=1 code=DISPATCHED' 'r40 OPINION.RECEIVE ok=1 code=SENT' 'r44 OPINION.SEND ok=1 code=DISPATCHED'; do
  grep -F -- "$want" "$WORK/op-svc1.txt" >/dev/null || { echo "FAIL GW42 missing: $want"; exit 1; }
done
echo "PASS GW42 one effect per dispatched send (r39, r44), carrying no key or header; every other request NONE"
CGW_SKIP=r44 "$REXX_BIN" "$WITH22" service_local.rex SERVICE cornerman_requests_opinion.txt > "$WORK/op-skip.log" 2>&1
grep -F 'r45 OPINION.RECEIVE ok=0 code=NOT_DISPATCHED' "$WORK/op-skip.log" >/dev/null || { grep '^r4[4-6]' "$WORK/op-skip.log"; echo "FAIL GW45 the answer to an UNCERTAIN send was not refused"; exit 1; }
echo "PASS GW45 (outside the grid) with r44 left out as an UNCERTAIN request is, quote B's answer is refused NOT_DISPATCHED"
[ -z "$(ls -A "$CGW_SCRATCH")" ] || { echo "FAIL a scratch folder was left behind"; exit 1; }
ACC6='SERVICE CORNERMAN: 46 requests; replies wrong 0, state after a reply wrong 0, UNCERTAIN 1, external effects 2 seen, missing 0, done twice 0'
grid6() {   # scenario, log, events, label: exits on failure
  export GRID_EVENTS="$3"
  rc=0; REPO_ROOT="$REPO_ROOT" "$EMU20/bin/grid-emulator" "$1" > "$2" 2>&1 || rc=$?
  grep -E 'EXPECT FAILED|GRID SCENARIO|SERVICE CORNERMAN:|UNCERTAIN CORNERMAN|REPLY CORNERMAN r44' "$2" "$3" | cut -c1-220 || true
  [ "$rc" = "0" ] && grep -Fx 'GRID SCENARIO PASS' "$2" >/dev/null || { echo "FAIL $4 exit $rc"; exit 1; }
  grep -F "$ACC6" "$3" >/dev/null || { echo "FAIL $4 acceptance line"; exit 1; }
  for needle in 'Analyst B' 'independently confirms' 'pound is trading' 'rates.example.test' 'without a visa' 'TESTKEY'; do
    if grep -F -- "$needle" "$3" >/dev/null; then echo "FAIL $4 the grid log holds tenant text or a key ($needle)"; exit 1; fi
  done
}
echo "== GW45, GW46: threads mode, UK and US"
grid6 "$HERE/cornerman_opinion.scn" "$WORK/op-uk.log" "$WORK/op-uk-events.log" "GW45-GW46 UK"
grid6 "$HERE/cornerman_opinion_us.scn" "$WORK/op-us.log" "$WORK/op-us-events.log" "GW45-GW46 US"
echo "PASS GW45 GW46"
echo "== GW47: process mode, cornerman_opinion_processes.scn"
st=0; run_processes "$HERE/cornerman_opinion_processes.scn" "$WORK/op-proc.log" "$WORK/op-proc-events.log" || st=$?
grep -E 'EXPECT|GRID SCENARIO|SERVICE CORNERMAN' "$WORK/op-proc.log" | cut -c1-220 || true
echo "-- GW47 timeline: kills, repair, promotion, loading and UNCERTAIN (process mode)"
grep -hE 'KILL SITE|KILL MI|REVIVE|REPAIR|PROMOTED|LOADED|LOAD WAITING|UNCERTAIN CORNERMAN|STORAGE node' "$WORK/op-proc-events.log" "$WORK/op-proc.log" 2>/dev/null | cut -c1-200 | sort -u || true
if [ "$st" = "2" ]; then echo "SKIP GW47: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox)"
elif [ "$st" = "0" ]; then
  grep -F "$ACC6" "$WORK/op-proc-events.log" "$WORK/op-proc.log" >/dev/null 2>&1 || { echo "FAIL GW47 acceptance line"; exit 1; }
  echo "PASS GW47"
else echo "FAIL GW47"; exit 1; fi
if [ "$dev3st" = "2" ] || [ "$dev4st" = "2" ] || [ "$dev5st" = "2" ] || [ "$st" = "2" ]; then echo "PASS oorexx_cornerman_grid_witness v0.1-dev6 (threads mode; process mode SKIPPED here)"
else echo "PASS oorexx_cornerman_grid_witness v0.1-dev6"; fi
