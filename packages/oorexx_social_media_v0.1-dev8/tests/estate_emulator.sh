#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EMULATOR="${REPO_ROOT:-}/packages/rexxos_grid_emulator_v0.1-dev17"
if [ ! -f "$EMULATOR/bin/grid-emulator" ]; then
  if [ "${SOCIAL_EMULATOR_REQUIRED:-0}" = 1 ]; then
    echo 'FAIL: pinned estate emulator v0.1-dev17 unavailable' >&2; exit 2
  fi
  echo 'NOT RUN: estate emulator v0.1-dev17 not mounted; set REPO_ROOT on estate'
  exit 0
fi
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp "$ROOT/estate/"* "$WORK/"
: "${GRID_CLOCK:=VIRTUAL}"
# A real scenario uses the estate emulator's own MI/MU routing, lease,
# quorum, site-loss and non-replayable side-effect handling.
GRID_CLOCK="$GRID_CLOCK" "${EMULATOR}/bin/grid-emulator" "$WORK/social_grid.scn" --quiet >"$WORK/log.txt" 2>&1 || { tail -70 "$WORK/log.txt"; exit 1; }
grep -q '^GRID SCENARIO PASS$' "$WORK/log.txt" || { tail -70 "$WORK/log.txt"; exit 1; }
echo 'PASS: social grid emulator scenario (100 calls; UK residency; site loss; uncertain outbound; no double-send)'
