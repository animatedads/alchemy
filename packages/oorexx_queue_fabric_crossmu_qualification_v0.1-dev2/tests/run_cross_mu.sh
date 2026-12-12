#!/usr/bin/env bash
# Host-only qualification; actual MI code never invokes a shell.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?exact accepted estate checkout required}"
P="$REPO_ROOT/packages"
EMU="$P/rexxos_grid_emulator_v0.1-dev11"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log" GRID_SEED=31415
mode=${1:?direct or relay}
case "$mode" in
 direct)
   cp "$ROOT/scenarios/service_cross_mu.scn" "$WORK/"
   cp "$EMU/examples/LedgerService.cls" "$EMU/examples/ledger_requests_60.txt" "$WORK/"
   set +e
   timeout -k 10 330 "$EMU/bin/grid-emulator" "$WORK/service_cross_mu.scn" --quiet > "$WORK/direct.log" 2>&1
   rc=$?
   set -e
   cat "$WORK/direct.log"
   test "$rc" = 0
   grep -Fx 'GRID SCENARIO PASS' "$WORK/direct.log"
   grep -F 'crypto provider foreign.openssl.crypto' "$GRID_EVENTS"
   ;;
 relay)
   export REXX_PATH="$EMU/src:$EMU/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev8/src:$P/alchemy_objects_v0.8/src:$P/newshell_llm_v0.1-dev11/src:$P/oorexx_storage_fabric_v0.1-dev23/src${REXX_PATH:+:$REXX_PATH}"
   export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
   timeout -k 5 30 "${REXX_BIN:-rexx}" "$ROOT/tests/test_relay_route.rex"
   ;;
 *) exit 2;;
esac
