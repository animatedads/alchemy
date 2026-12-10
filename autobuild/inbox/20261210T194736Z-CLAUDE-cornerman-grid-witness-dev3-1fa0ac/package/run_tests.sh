#!/usr/bin/env bash
# oorexx_cornerman_grid_witness v0.1-dev3 tests (GW01-GW19).  Architecture: Tom Dyer.
# Coding: Claude (Opus 5.5) dev1, dev2; Claude (Fable 5.2) dev3; Cornerman chat, 10 Dec 2026.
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

echo "== GRID process mode, one OS process per MI: fronted_processes.scn (GW14, GW15)"
set +e; run_processes "$HERE/fronted_processes.scn" "$WORK/proc.log" "$WORK/proc-events.log"; st=$?; set -e
grep -vF 'committed, mirrored' "$WORK/proc.log" | tail -45 | cut -c1-220
if [ "$st" = "2" ]; then
  echo "SKIP GW14 GW15 GW18 GW19: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox; see GW16)"
  echo "PASS oorexx_cornerman_grid_witness v0.1-dev3 (threads mode; process mode SKIPPED here)"
  exit 0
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
echo "PASS oorexx_cornerman_grid_witness v0.1-dev3"
