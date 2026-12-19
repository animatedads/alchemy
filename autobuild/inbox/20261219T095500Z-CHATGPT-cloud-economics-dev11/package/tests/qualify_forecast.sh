#!/usr/bin/env bash
set -euo pipefail
BASE=$(cd "$(dirname "$0")/.." && pwd)
: "${REXX_BIN:?Specify ooRexx 5.3.0 executable}"
REXX_PATH="$BASE/src:${REXX_PATH:-}" "$REXX_BIN" "$BASE/tests/test_forecast_qualification.rex" "$BASE"
REXX_PATH="$BASE/tests/emulator:${REXX_PATH:-}" "$REXX_BIN" "$BASE/tests/emulator/test_grid_job.rex"
"$BASE/tests/test_forecast_cli.sh"
