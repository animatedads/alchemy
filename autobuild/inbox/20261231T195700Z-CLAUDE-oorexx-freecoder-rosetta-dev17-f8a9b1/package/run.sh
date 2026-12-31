#!/usr/bin/env bash
# Launcher: sets REXX_PATH from the estate packages (bin/estate_env.sh), then runs bin/fc_rosetta.rex.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
source "$ROOT/bin/estate_env.sh"
exec "$REXX" "$ROOT/bin/fc_rosetta.rex" "$@"
