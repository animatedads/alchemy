#!/bin/sh
set -eu
cd "$(dirname "$0")"
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
: "${REPO_ROOT:?set REPO_ROOT to an actual Alchemy checkout}"
export REPO_ROOT
# No TCP fallback. Keep the original dev17/dev18 gates independently.
export GRID_QF_CARRIER=xtp-udp
EMU="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev22/bin/grid-emulator"
[ -f "$EMU" ] || { echo 'BLOCKED: estate emulator dev22 unavailable' >&2; exit 2; }
events=$(mktemp -d)
trap 'rm -rf "$events"' EXIT HUP INT TERM
for scenario in split failover fvey_xtp; do
  log="$events/$scenario.events"
  GRID_EVENTS="$log" bash "$EMU" "$PWD/$scenario.scn"
  grep -F 'AUDIT labelled items on MIs outside their label' "$log" | grep -F 'zones: 0' >/dev/null
  grep -F 'AUDIT SPLIT: commits at an epoch older than one already committed: 0' "$log" >/dev/null
  grep -F 'AUDIT PLATFORMS:' "$log" | grep -F 'refused: 0; MIs up without a declaration: 0' >/dev/null
  if [ "$scenario" != split ]; then
    grep -F 'XTP over UDP' "$log" >/dev/null
    grep -F 'PLATFORM LOCAL SLOTS 4/4' "$log" >/dev/null
  fi
  if grep -Ei 'synthetic-secret|73796e7468657469632d736563726574' "$log"; then exit 1; fi
done
