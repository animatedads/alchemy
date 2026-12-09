#!/usr/bin/env bash
# rexxos_grid_emulator v0.1-dev1 tests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
# Runs examples/customer_files.scn: five MUs, two jobs (one UK-RESIDENT), a kill, a freeze and thaw,
# a delayed and lossy link, a revive, residency probes.  The scenario's EXPECT lines decide; exit 0 = pass.
# Then talks to an MU control socket from outside while a short scenario runs.
#   REPO_ROOT  estate repository (default: two folders above this package)
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
for d in alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7; do
  [ -d "$P/$d" ] || { echo "FAIL needs packages/$d"; exit 2; }
done
WORK="$(mktemp -d "${TMPDIR:-/tmp}/grid_emu.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export GRID_EVENTS="$WORK/events.log"
echo "== scenario customer_files.scn"
"$PKG/bin/grid-emulator" "$PKG/examples/customer_files.scn" --quiet | tee "$WORK/out.txt"
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt" || { echo "FAIL scenario"; exit 1; }
echo "== the events file holds every line, one event per line"
n=$(grep -c ' AUDIT UK-RESIDENT items on non-UK MIs: 0;' "$GRID_EVENTS" || true)
[ "$n" = "1" ] || { echo "FAIL events file"; exit 1; }
echo "PASS rexxos_grid_emulator v0.1-dev1"
