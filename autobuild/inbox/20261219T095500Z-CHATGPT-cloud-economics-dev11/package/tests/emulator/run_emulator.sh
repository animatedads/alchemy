#!/usr/bin/env bash
# Run the real estate grid and require its own positive verdict.
set -euo pipefail
BASE=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
: "${REPO_ROOT:?REPO_ROOT must identify the real Alchemy estate checkout}"
GRID_EMULATOR_ROOT=${GRID_EMULATOR_ROOT:-$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17}
[[ -f "$GRID_EMULATOR_ROOT/bin/grid-emulator.rex" && -x "$GRID_EMULATOR_ROOT/bin/grid-emulator" ]] || {
  echo 'GRID_EMULATOR_NOT_INSTALLED: qualification unavailable' >&2; exit 4;
}
[[ -n "${REXX_BIN:-}" && -x "$REXX_BIN" ]] || {
  echo 'REXX_BIN must identify a tested ooRexx interpreter' >&2; exit 4;
}
# Keep the complete transcript only when explicitly requested.
log=$(mktemp)
trap 'rm -f "$log"' EXIT
export GRID_CLOCK=${GRID_CLOCK:-REAL} REXX_BIN
export REXX_PATH="$BASE/src:${REXX_PATH:-}"
printf 'GRID QUALIFICATION clock=%s interpreter=%s\n' "$GRID_CLOCK" "$REXX_BIN"
"$REXX_BIN" -v
set +e
"$GRID_EMULATOR_ROOT/bin/grid-emulator" "$BASE/tests/emulator/cloud_economics.scn" 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
set -e
if [[ -n "${GRID_EVIDENCE_LOG:-}" ]]; then
  cp -- "$log" "$GRID_EVIDENCE_LOG"
fi
if (( status != 0 )); then
  echo "GRID QUALIFICATION FAILED: emulator exit $status" >&2
  exit "$status"
fi
# A zero exit alone can conceal a wrapper that never ran the scenario.
grep -Fxq 'GRID SCENARIO PASS' "$log" || {
  echo 'GRID QUALIFICATION FAILED: missing grid verdict' >&2; exit 1;
}
while IFS= read -r expected; do
  awk -v expected="$expected" '
    { line=$0; if (sub(/^EXPECT ok[[:space:]]+/, "", line) && line==expected) found=1 }
    END { exit !found }' "$log" || {
    echo "GRID QUALIFICATION FAILED: missing expectation: $expected" >&2; exit 1;
  }
done < <(sed -n 's/^EXPECT //p' "$BASE/tests/emulator/cloud_economics.scn")
echo 'GRID QUALIFICATION PASS: all declared positive expectations witnessed'
