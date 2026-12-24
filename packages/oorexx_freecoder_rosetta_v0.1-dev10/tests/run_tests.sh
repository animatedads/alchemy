#!/usr/bin/env bash
# Offline test runner: same environment as run.sh (bin/estate_env.sh), then tests/test_fc_rosetta.rex.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 18 Dec 2026.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
chmod +x "$ROOT/tests/fixtures/fake_curl.sh" "$ROOT/run.sh" "$ROOT/credit.sh"
source "$ROOT/bin/estate_env.sh"
exec "$REXX" "$ROOT/tests/test_fc_rosetta.rex"
