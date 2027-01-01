#!/usr/bin/env bash
# Offline test runner of the free-coder door. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/bin/estate_env.sh"
exec "$REXX" "$ROOT/tests/test_fc_door.rex"
