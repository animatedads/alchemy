#!/usr/bin/env bash
# A REAL GridEmulator scenario, not a replacement simulator.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/../.." && pwd)"
REPO_ROOT="${ALCHEMY_REPO_ROOT:-${REPO_ROOT:-}}"
if [[ -z "$REPO_ROOT" || ! -d "$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17" ]]; then
  echo 'FAIL: accepted Alchemy repository with rexxos_grid_emulator_v0.1-dev17 required' >&2
  exit 2
fi
GRID="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
command -v rexx >/dev/null || { echo 'FAIL: native rexx missing' >&2; exit 2; }
# The Grid parser resolves request filenames from the scenario work directory;
# stage only our scenario and requests, never modify accepted estate source.
WORK="$(mktemp -d "${TMPDIR:-/tmp}/compute_mu_grid.XXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
cp "$PKG/tests/estate/remote_compute.scn" "$WORK/remote_compute.scn"
cp "$PKG/tests/estate/remote_compute_requests.txt" "$WORK/remote_compute_requests.txt"
cp "$PKG/src/RemoteComputeGridProbe.cls" "$WORK/RemoteComputeGridProbe.cls"
# Grid's package-root resolver uses the accepted repository, while our test-only
# class is exposed via REXX_PATH. No alternate allocator, grid or MI is implemented.
export REXX_PATH="$PKG/src${REXX_PATH:+:$REXX_PATH}"
export REPO_ROOT="$REPO_ROOT"
export GRID_WORK="$WORK"
export GRID_EVENTS="$WORK/events.log"
"$GRID/bin/grid-emulator" "$WORK/remote_compute.scn" --quiet > "$WORK/run.log" 2>&1 || { tail -120 "$WORK/run.log"; exit 1; }
grep -q '^GRID SCENARIO PASS$' "$WORK/run.log" || { cat "$WORK/run.log"; exit 1; }
for token in 'SERVING RCMU.P1 UK-RESIDENT' 'AUDIT UK-RESIDENT items on non-UK MIs: 0' 'AUDIT SPLIT: commits at an epoch older than one already committed: 0'; do
  grep -Fq "$token" "$WORK/events.log" || { echo "FAIL missing estate evidence: $token"; tail -120 "$WORK/events.log"; exit 1; }
done
cat "$WORK/run.log" | tail -12
echo 'PASS remote compute MU GridEmulator dev17 residency/probe scenario'
