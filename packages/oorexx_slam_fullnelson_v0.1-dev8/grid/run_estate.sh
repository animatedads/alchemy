#!/bin/sh
set -eu
cd "$(dirname "$0")"
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
: "${REPO_ROOT:?set REPO_ROOT to an actual Alchemy checkout}"
export REPO_ROOT
version="${1:-18}"
case "$version" in 17|18) ;; *) echo "Invalid emulator revision" >&2; exit 2;; esac
EMU="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev${version}/bin/grid-emulator"
[ -f "$EMU" ] || { echo "BLOCKED: estate emulator dev${version} unavailable" >&2; exit 2; }
events=$(mktemp -d)
trap 'rm -rf "$events"' EXIT HUP INT TERM
for scenario in split failover; do
  GRID_EVENTS="$events/$scenario.events" bash "$EMU" "$PWD/$scenario.scn"
  grep -F 'AUDIT UK-RESIDENT items on non-UK MIs: 0' "$events/$scenario.events" >/dev/null
  if grep -Ei 'synthetic-secret|73796e7468657469632d736563726574' "$events/$scenario.events"; then exit 1; fi
done
