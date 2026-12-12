#!/usr/bin/env bash
# Host test launcher only; no shell runs in the MI job.
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?accepted estate root required}"
export REPO_ROOT="$ALCHEMY_REPO_ROOT"
exec bash "$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator" "$(pwd)/tests/auth_failover.scn"
