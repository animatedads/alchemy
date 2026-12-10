#!/usr/bin/env bash
# oorexx_cornerman_grid_witness v0.1-dev2 tests (GW01-GW16).  Architecture: Tom Dyer.
# Coding: Claude (Opus 5.5), Cornerman chat, 10 Dec 2026.  Host-only harness, not code in an MI.
# Uses, unchanged: rexxos_grid_emulator v0.1-dev6 (grid chat; vendored, checked blob by blob, GW12), Memory
# Fabric's native core (oorexx_memory_fabric_xtp_candidate11/core), oorexx_cornerman v0.1-dev17.
#   REPO_ROOT                 the accepted estate checkout
#   CGW_ALLOW_PROCESS_SKIP=1  only in a sandbox where Queue Fabric sockets cannot work (GW16); never on the host
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
: "${REPO_ROOT:?point REPO_ROOT at the accepted estate checkout}"
P="$REPO_ROOT/packages"
EMU="$HERE/vendor/rexxos_grid_emulator_v0.1-dev6"
CORE="$P/oorexx_memory_fabric_xtp_candidate11/core"
CM="$P/oorexx_cornerman_v0.1-dev17"
REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
NEED="$CORE $CM alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6
 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev7 oorexx_storage_fabric_v0.1-dev23 alchemy_objects_v0.8
 newshell_llm_v0.1-dev11 oorexx_slam_sleeperhold_v0.3"
for d in $NEED; do case "$d" in /*) t="$d";; *) t="$P/$d";; esac; test -d "$t" || { echo "BLOCKED missing $t"; exit 2; }; done

echo "== GW12: the vendored emulator dev6 is the grid chat's submission, unchanged"
n=0
while read -r blob file; do
  [ "$(git hash-object "$EMU/$file")" = "$blob" ] || { echo "FAIL GW12 $file differs from the grid chat's dev6"; exit 1; }
  n=$((n+1))
done < "$HERE/pins/emulator-dev6.blobs"
echo "PASS GW12 $n files match autobuild-submit/20261210T015910Z-CLAUDE-grid-emulator-dev6-bulldozer-2372ac"
test "$(git hash-object "$CORE/src/MemoryFabricMemoryBlock.cls")" = 53941941aa5abdcaf656bf8436c68c139c806b97
test "$(git hash-object "$CORE/native/memory_block_connector.cpp")" = 788a68a6315f843792555a8e4beaeb164f2cebec
test "$(git hash-object "$CM/CornermanFronted.cls")" = "$(cat "$HERE/pins/CornermanFronted.cls.git")"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/cm-grid.XXXXXX"); trap 'rm -rf "$WORK"' EXIT
cp -a "$CORE" "$WORK/core"
make -C "$WORK/core/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE" > "$WORK/make.log" 2>&1 || { tail -20 "$WORK/make.log"; echo "FAIL native build"; exit 1; }
# Cornerman dev17's own search path, crypto 0.8.6 for 0.8.5 (the emulator loads 0.8.6 into the same interpreter)
CMPATH="$CM"
for d in oorexx_slam_sleeperhold_v0.3 oorexx_spreadsheet_intentions/src oorexx_callback_auth/src oorexx_crypto_auth/src \
         oorexx_https_server_v0.4.4/rexx alchemy_secured_dispatch_v0.1-dev6/src oorexx_access_roles_v0.1-dev3/src \
         oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning oorexx_cornerman_provider_gateway_v0.1-dev3 \
         oorexx_access_permissions_v0.2/src institutional_policy_v0.8/src security_effect_v0.14/src wire_ui_server_v0.17/src \
         oorexx_posix_v0.1-dev1/src oorexx_posix_v0.1-dev1/src/providers oorexx_archive_v0.1-dev1/src oorexx_compress_v0.1-dev5/src \
         oorexx_rexxsql_backend_v0.1.1/src oorexx_native_database_backends/src; do CMPATH="$CMPATH:$P/$d"; done
Q="$P/oorexx_queue_fabric_v0.9-dev7/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src"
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

echo "== GRID process mode, one OS process per MI: fronted_processes.scn (GW14, GW15)"
export GRID_EVENTS="$WORK/proc-events.log"
set +e; REPO_ROOT="$REPO_ROOT" "$EMU/bin/grid-emulator" "$HERE/fronted_processes.scn" > "$WORK/proc.log" 2>&1; rc=$?; set -e
grep -vF 'committed, mirrored' "$WORK/proc.log" | tail -45 | cut -c1-220
if [ "$rc" != "0" ]; then
  # GW16: skipped only where it cannot run at all, and only when asked to
  if [ "${CGW_ALLOW_PROCESS_SKIP:-0}" = "1" ] && ! grep -F ' ALIVE at ' "$WORK/proc.log" >/dev/null && grep -F 'SOCKET_WRITE_FAILED' "$WORK/proc.log" >/dev/null; then
    echo "SKIP GW14 GW15: no MI reached ALIVE; every Queue Fabric listener refused with SOCKET_WRITE_FAILED (this sandbox; see GW16)"
    echo "PASS oorexx_cornerman_grid_witness v0.1-dev2 (threads mode; process mode SKIPPED here)"
    exit 0
  fi
  echo "FAIL process mode exit $rc"; exit 1
fi
grep -Fx 'GRID SCENARIO PASS' "$WORK/proc.log" >/dev/null || { echo "FAIL process mode"; exit 1; }
awk '/ KILL MI-LON \(by scenario\)/ { killed=1 } /PROMOTED: now RUNNING FR[.]P1 at epoch 2 from committed step / { if (killed && $NF >= 9 && $NF < 32) promoted=1; else bad=1 } END { exit !(killed && promoted && !bad) }' "$GRID_EVENTS" || { echo "FAIL GW14 promotion"; exit 1; }
for needle in '@example.co.uk' 'Ailsa' 'Pringle' 'prefers phone'; do
  if grep -F -- "$needle" "$GRID_EVENTS" >/dev/null; then echo "FAIL GW10 process-mode log holds row data ($needle)"; exit 1; fi
done
kib=$(grep -o 'rssKiB=[0-9]*' "$GRID_EVENTS" | head -1 | cut -d= -f2)
[ -n "$kib" ] || { echo "FAIL GW15 no rssKiB in the NSH answer"; exit 1; }
mb=$(( (kib + 1023) / 1024 ))
echo "MEMORY live MI at step 20, running Cornerman's Fronted step: resident ${mb} MB (${kib} KiB)"
[ "$mb" -lt 112 ] || { echo "FAIL GW15 ${mb} MB is not below 112 MB"; exit 1; }
echo "PASS GW14 GW15"
echo "PASS oorexx_cornerman_grid_witness v0.1-dev2"
