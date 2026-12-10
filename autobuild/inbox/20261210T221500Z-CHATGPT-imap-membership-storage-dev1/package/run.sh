#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="${ALCHEMY_REPO_ROOT:?}"
export REPO_ROOT
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev10"
export REXX_PATH="$HERE:$P/imap_membership_service_witness_v0.1-dev1:$P/oorexx_imap_v0.1-dev18/src:$GRID/src:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
rexx -v
rexx "$HERE/test_storage_service.rex"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export GRID_WORK="$work/positive"; mkdir "$GRID_WORK"
export GRID_EVENTS="$GRID_WORK/events.log"
bash "$GRID/bin/grid-emulator" "$HERE/storage.scn" --quiet
grep -F "SERVICE OBJECTS MAIL: 1 objects, each at 2 lawful sites with the right digest: 1" "$GRID_EVENTS"
grep -F "counting a destroyed incarnation: 0" "$GRID_EVENTS"
grep -F "DUPLICATE MAIL.P1 request r6" "$GRID_EVENTS"
grep -F "PASS MAIL UK-RESIDENT service: 16 requests answered in order" "$GRID_EVENTS"
cat "$GRID_EVENTS"
export GRID_WORK="$work/negative"; mkdir "$GRID_WORK"
export GRID_EVENTS="$GRID_WORK/events.log"
if GRID_NEGATIVE_CONTROL=single-copy bash "$GRID/bin/grid-emulator" "$HERE/negative.scn" --quiet >"$work/negative.log" 2>&1; then
  echo "FAIL one-copy control accepted"; cat "$work/negative.log"; exit 1
fi
cat "$work/negative.log"
grep -F "LOAD WAITING MAIL.P1" "$GRID_EVENTS"
if grep -Fq "PASS MAIL UK-RESIDENT service:" "$GRID_EVENTS"; then exit 1; fi
echo "PASS negative single-copy control failed on lost committed membership"
