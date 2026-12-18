#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
: "${REPO_ROOT:?REPO_ROOT or ALCHEMY_REPO_ROOT must identify the estate repository}"
: "${GRID_ROOT:?GRID_ROOT must identify grid emulator dev17}"
test -x "$GRID_ROOT/bin/grid-emulator"
export REPO_ROOT
export REXX_PATH="$ROOT/src:$ROOT/estate"
# Run under virtual time; no wall-clock assumptions in the service.
export GRID_CLOCK=VIRTUAL
exec "$GRID_ROOT/bin/grid-emulator" "$ROOT/estate/legal_interrogation.scn"
