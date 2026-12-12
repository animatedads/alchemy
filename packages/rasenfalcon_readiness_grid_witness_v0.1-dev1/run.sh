#!/usr/bin/env bash
# Host test entry only; no shell in the handed MI class.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
: "${REPO_ROOT:?estate checkout required}"
arch="$REPO_ROOT/packages/oorexx_architecture_intentions/src"
grid="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
test "$(git hash-object "$arch/ArchitectureRasenFalconBaseline.cls")" = e97098f9de3f94cab3b43b0eecd52be70c887132
test "$(git hash-object "$arch/ArchitectureServiceReadiness.cls")" = b5a282af8a9433ff4300bbb4fc24a946270a3510
export REXX_PATH="$here/src:$arch${REXX_PATH:+:$REXX_PATH}"
"${REXX_BIN:-rexx}" "$here/tests/local.rex"
exec bash "$grid/bin/grid-emulator" "$here/readiness.scn"
