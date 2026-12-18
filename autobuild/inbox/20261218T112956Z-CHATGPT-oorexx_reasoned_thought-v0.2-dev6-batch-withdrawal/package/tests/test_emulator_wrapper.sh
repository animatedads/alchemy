#!/bin/sh
# A wrapper transport check, NOT an estate emulator qualification.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM
mkdir -p "$TMP/packages/rexxos_grid_emulator_v0.1-dev17/bin" "$TMP/packages/oorexx_foreign_runtime_v0.22.6"
cat > "$TMP/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
[ "$GRID_CLOCK" = VIRTUAL ] && [ "$GRID_SEED" = 42 ]
[ -f "$1" ]
printf '%s\n' 'WRAPPER_TRANSPORT_ONLY_PASS'
FAKE
out=$(REPO_ROOT="$TMP" REXX_BIN="${REXX_BIN:-rexx}" sh "$ROOT/tests/run_grid_emulator.sh")
[ "$out" = 'WRAPPER_TRANSPORT_ONLY_PASS' ]
# Missing real estate is fail-closed, never mock PASS.
if REPO_ROOT="$TMP/missing" sh "$ROOT/tests/run_grid_emulator.sh" >"$TMP/missing.out" 2>&1; then
  echo 'FAIL wrapper unexpectedly accepted missing estate' >&2
  exit 1
fi
echo 'PASS wrapper calls bash shebang with virtual seed and scenario path'
echo 'PASS absent estate closure is blocked'
echo 'ESTATE GRID WRAPPER TRANSPORT: 2 PASS, 0 FAIL (not a Grid scenario run)'
