#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
export REPO_ROOT="${ALCHEMY_REPO_ROOT:?}"
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev17"
BASE="$P/imap_membership_storage_witness_v0.1-dev1"
# The test stages the exact accepted service and request fixture; no copied engine.
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cp "$BASE/ImapStorageMembershipService.cls" "$BASE/requests.txt" "$work/"
cmp "$BASE/ImapStorageMembershipService.cls" "$work/ImapStorageMembershipService.cls"
cp "$HERE/"*.scn "$work/"
export REXX_PATH="$P/imap_membership_service_witness_v0.1-dev1:$P/oorexx_imap_v0.1-dev18/src${REXX_PATH:+:$REXX_PATH}"
export GRID_CLOCK=REAL
unset GRID_NEGATIVE_CONTROL
rexx -v
for scenario in majority minority relay; do
  export GRID_WORK="$work/$scenario"; mkdir "$GRID_WORK"
  export GRID_EVENTS="$GRID_WORK/events.log"
  echo "RUN $scenario with accepted grid dev17 and membership storage dev1"
  if ! bash "$GRID/bin/grid-emulator" "$work/$scenario.scn" --quiet >"$GRID_WORK/run.log" 2>&1; then
    cat "$GRID_WORK/run.log"
    if test -f "$GRID_EVENTS"; then tail -150 "$GRID_EVENTS"; fi
    exit 1
  fi
  cat "$GRID_WORK/run.log"
  grep -Fx 'GRID SCENARIO PASS' "$GRID_WORK/run.log"
  grep -F 'AUDIT SPLIT: commits at an epoch older than one already committed: 0' "$GRID_EVENTS"
  grep -F 'SERVICE OBJECTS MAIL: 1 objects, each at 2 lawful sites with the right digest: 1' "$GRID_EVENTS"
  grep -F 'PASS MAIL UK-RESIDENT service: 16 requests answered in order' "$GRID_EVENTS"
  grep -F '0 UNCERTAIN, not repeated; no external effect twice' "$GRID_EVENTS"
  grep -F 'AUDIT UK-RESIDENT items on non-UK MIs: 0' "$GRID_EVENTS"
  if [[ "$scenario" == relay ]]; then
    grep -F 'frames through an MU unlawful for their label: 0' "$GRID_EVENTS"
    grep -F 'KILL SITE uk-bristol' "$GRID_EVENTS"
    grep -F 'HEAL MU-GLA <-> MU-CAR' "$GRID_EVENTS"
  fi
  echo "PASS IMAP $scenario"
done
