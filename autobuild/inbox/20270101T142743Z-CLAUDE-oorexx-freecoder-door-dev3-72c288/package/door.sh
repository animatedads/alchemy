#!/usr/bin/env bash
# Launcher of the free-coder door: sets the estate paths, then runs bin/fc_door.rex.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), free-coder chat, 1 Jan 2027.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
source "$ROOT/bin/estate_env.sh"
exec "$REXX" "$ROOT/bin/fc_door.rex" "$@"
