#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
export REPO_ROOT="${ALCHEMY_REPO_ROOT:?}"
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev17"
BASE="$P/imap_membership_storage_witness_v0.1-dev1"
export REXX_PATH="$HERE:$BASE:$P/imap_membership_service_witness_v0.1-dev1:$P/oorexx_imap_v0.1-dev18/src:$GRID/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
rexx -v
rexx "$HERE/test_scope.rex"
rexx "$HERE/test_service.rex" "$HERE/requests.txt" "$HERE/expected.txt"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK"
export GRID_EVENTS="$WORK/events.log"
export GRID_CLOCK=REAL
unset GRID_NEGATIVE_CONTROL
bash "$GRID/bin/grid-emulator" "$HERE/partition.scn" --quiet
grep -F 'SERVICE OBJECTS MAIL: 3 objects, each at 2 lawful sites with the right digest: 3' "$GRID_EVENTS"
grep -F 'AUDIT SPLIT: commits at an epoch older than one already committed: 0' "$GRID_EVENTS"
grep -F 'PASS MAIL UK-RESIDENT service: 16 requests answered in order' "$GRID_EVENTS"
grep -F 'DUPLICATE MAIL.P1 request r6' "$GRID_EVENTS"
echo 'PASS three independent scopes through process-mode estate partition'
