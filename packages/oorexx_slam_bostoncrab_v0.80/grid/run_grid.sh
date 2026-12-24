#!/bin/sh
# run_grid.sh - run a Boston Crab scenario in the grid emulator (v0.55).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2). The emulator: the grid chat's rexxos_grid_emulator v0.1-dev8,
# run as published; this script only sets the paths, as its own bin/grid-emulator does, with two differences:
#   - Storage Fabric is v0.1-dev23-precision2. The emulator's launcher puts dev23 first, and dev23's
#     StorageStreaming.cls requires "src/StorageFabric.cls", so StoragePeer.cls cannot load from it
#     (reported, REQ-00009767).
#   - Boston's own folders follow, so the MIs find the job's packages and the compiled vocabulary.
# usage: sh grid/run_grid.sh <scenario file> [--quiet]      (from the package root; ALCHEMY_REPO_ROOT set)
#   BOSTON_GRID_EMU     another emulator package folder (v0.56: dev9, which hosts resident services, before it
#                       is published)
#   BOSTON_GRID_QF_SRC  another Queue Fabric src folder (a sandbox whose ooRexx build's StreamSocket~charOut
#                       returns the count written cannot use Queue Fabric dev8 as published; REQ-00009769)
#   GRID_EVENTS         the emulator's events file, as for its own launcher
set -e
PKG="$(cd "$(dirname "$0")/.." && pwd)"
[ -n "$ALCHEMY_REPO_ROOT" ] || { echo "FAIL ALCHEMY_REPO_ROOT is not set"; exit 2; }
P="$ALCHEMY_REPO_ROOT/packages"
EMU="${BOSTON_GRID_EMU:-$P/rexxos_grid_emulator_v0.1-dev8}"
QF="${BOSTON_GRID_QF_SRC:-$P/oorexx_queue_fabric_v0.9-dev8/src}"
for d in "$EMU" "$QF" "$P/alchemy_rto_core_v0.1-dev6" "$P/oorexx_storage_fabric_v0.1-dev23-precision2" "$P/newshell_llm_v0.1-dev11"; do
  [ -d "$d" ] || { echo "FAIL needs $d"; exit 2; }
done
(cd "$PKG" && rexx compile.rex . > /dev/null)
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
export REXX_PATH="$EMU/src:$EMU/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$QF:$P/oorexx_storage_fabric_v0.1-dev23-precision2/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src:$PKG:$PKG/wordnet:$PKG/grid:$P/oorexx_reasoned_thought_v0.1/src:$P/structured_utterance_v0.3/src"
export GRID_REXX="$(command -v rexx)"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec rexx "$EMU/bin/grid-emulator.rex" "$@"
