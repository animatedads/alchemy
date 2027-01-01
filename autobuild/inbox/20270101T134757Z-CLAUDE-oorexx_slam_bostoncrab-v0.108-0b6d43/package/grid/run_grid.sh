#!/bin/sh
# run_grid.sh - run a Boston Crab scenario in the grid emulator (v0.55; v0.87: emulator dev68).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2; v0.87 Opus 5.6). The emulator: the grid chat's
# rexxos_grid_emulator v0.1-dev68, run as published. This script sets the paths its own bin/grid-emulator sets,
# with two differences:
#   - Storage Fabric is v0.1-dev23-precision2. The emulator's launcher puts dev23 on the path, and dev23's
#     StorageStreaming.cls requires "src/StorageFabric.cls", so StoragePeer.cls cannot load from it
#     (reported, REQ-00009767).
#   - Boston's own folders follow, so the MIs find the job's packages and the compiled vocabulary.
# Until v0.86 the emulator was dev8 (dev9 for the service). There a live that was promoted before its first commit
# sent its new backup a baseline at step 0, the backup refused it, and the job waited for ever. This chat reported
# it on 10 December (grid/boston_baseline0.scn); the emulator's dev22 fixed it. On a slow machine a live is often
# declared dead that early, so boston_read.scn stopped for good (27 December 2026).
# usage: sh grid/run_grid.sh <scenario file> [--quiet]      (from the package root; ALCHEMY_REPO_ROOT set)
#   BOSTON_GRID_EMU     another emulator package folder
#   GRID_QF_CARRIER     the emulator's carrier between an MI and its MU: tcp (the default here) or xtp-udp
#   GRID_EVENTS         the emulator's events file, as for its own launcher
set -e
PKG="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "$ALCHEMY_REPO_ROOT" ] || { echo "FAIL ALCHEMY_REPO_ROOT is not set"; exit 2; }
P="$ALCHEMY_REPO_ROOT/packages"
EMU="${BOSTON_GRID_EMU:-$P/rexxos_grid_emulator_v0.1-dev68}"
SF="$P/oorexx_storage_fabric_v0.1-dev23-precision2"
for d in "$EMU" "$SF" "$P/alchemy_rto_core_v0.1-dev6" "$P/oorexx_queue_fabric_v0.9-dev13" \
         "$P/newshell_llm_v0.1-dev14" "$P/oorexx_xtp_v0.1-dev38" "$P/oorexx_socket_provider" "$P/single_time_service_v0.10.1"; do
  [ -d "$d" ] || { echo "FAIL needs $d"; exit 2; }
done
(cd "$PKG" && rexx compile.rex . > /dev/null)
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
export GRID_PKG="$EMU"
export GRID_QF_CARRIER="${GRID_QF_CARRIER:-tcp}"
export REXX_PATH="$EMU/carrier/kit:$EMU/src:$EMU/bin:$P/oorexx_xtp_v0.1-dev38/rexx:$P/oorexx_socket_provider/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/single_time_service_v0.10.1/src:$P/oorexx_queue_fabric_v0.9-dev13/src:$SF/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev14/src:$PKG:$PKG/wordnet:$PKG/grid:$P/oorexx_reasoned_thought_v0.1/src:$P/structured_utterance_v0.3/src"
export GRID_REXX="$(command -v rexx)"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# the emulator's classes load XTP's native library whichever carrier is used; its own script builds it once
XLIB="$(bash "$EMU/bin/grid-xtp-native")"
export LD_LIBRARY_PATH="$XLIB:$LD_LIBRARY_PATH"
exec rexx "$EMU/bin/grid-emulator.rex" "$@"
