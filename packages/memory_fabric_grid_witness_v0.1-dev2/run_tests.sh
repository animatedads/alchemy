#!/usr/bin/env bash
# Host-only test harness, not code in an MI. Architecture: Tom Dyer; ChatGPT.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
: "${REPO_ROOT:?point REPO_ROOT at the accepted estate checkout}"
P="$REPO_ROOT/packages"
CORE="$P/oorexx_memory_fabric_xtp_candidate11/core"
EMU="$P/rexxos_grid_emulator_v0.1-dev1"
REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
for d in "$CORE" "$EMU" "$P/alchemy_rto_core_v0.1-dev6" "$P/oorexx_crypto_v0.8.6" "$P/runtime_reference_v0.4" "$P/oorexx_foreign_runtime_v0.22.6" "$P/oorexx_logging_v0.7"; do test -d "$d" || { echo "BLOCKED missing $d"; exit 2; }; done
# Verify the native sources independently checked in this sandbox.
test "$(git hash-object "$CORE/src/MemoryFabricMemoryBlock.cls")" = 53941941aa5abdcaf656bf8436c68c139c806b97
test "$(git hash-object "$CORE/native/memory_block_connector.cpp")" = 788a68a6315f843792555a8e4beaeb164f2cebec
test "$(git hash-object "$EMU/bin/grid-emulator.rex")" = "e5320bb1acddfe1995fd4eb018e5b7ce35710d87"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/mf-grid.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
cp -a "$CORE" "$WORK/core"
make -C "$WORK/core/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE"
export REXX_PATH="$WORK/core/src:$EMU/src:$EMU/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$WORK/core/build:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export GRID_EVENTS="$WORK/grid-events.log"
cd "$HERE"
"$REXX_BIN" memory_grid_witness.rex SMOKE "$WORK/smoke.bag"
"$REXX_BIN" memory_grid_witness.rex GRID "$WORK/grid.bag" "$EMU/bin/grid-emulator.rex" "$HERE/memory_pages.scn" | tee "$WORK/grid.log"
grep -Fx 'GRID SCENARIO PASS' "$WORK/grid.log"
# A crash before the scripted KILL must never masquerade as failover.
awk '/ KILL MI-LON \(by scenario\)/ { killed=1 } /PROMOTED: now RUNNING MF[.]P1 at epoch 2 from committed step / { if (killed && $NF >= 5 && $NF < 128) promoted=1; else bad=1 } END { exit !(killed && promoted && !bad) }' "$GRID_EVENTS"
echo 'PASS scripted kill preceded nonzero-step promotion'
grep -F 'MF_NATIVE_RELEASE allocated=0' "$WORK/grid.log"
echo 'PASS Memory Fabric native-core grid witness'
