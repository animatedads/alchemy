#!/bin/sh
# Host driver only. The MI service itself never executes a shell command.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
: "${REPO_ROOT:?set REPO_ROOT to the estate repository}"
P="$REPO_ROOT/packages"
GRID_PKG="$P/rexxos_grid_emulator_v0.1-dev17"
export GRID_PKG
# Do not invoke the stock launcher: it prepends Crypto 0.8.6.
export REXX_PATH="$ROOT/src:$GRID_PKG/src:$GRID_PKG/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/single_time_service_v0.10.1/src:$P/oorexx_queue_fabric_v0.9-dev8/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$ROOT/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
GRID_REXX=$(command -v "${REXX_BIN:-rexx}")
export GRID_REXX
export GRID_CLOCK=REAL GRID_SEED=13938
exec "$GRID_REXX" "$GRID_PKG/bin/grid-emulator.rex" "$ROOT/tests/estate/crypto_vectors.scn"
