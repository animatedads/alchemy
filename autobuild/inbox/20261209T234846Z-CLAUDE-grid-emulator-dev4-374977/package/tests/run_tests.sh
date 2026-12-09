#!/usr/bin/env bash
# rexxos_grid_emulator v0.1-dev4 tests.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9 Dec 2026.
# Runs examples/customer_files.scn: five MUs, two jobs (one UK-RESIDENT), a kill, a freeze and thaw,
# a delayed and lossy link, a revive, residency probes.  The scenario's EXPECT lines decide; exit 0 = pass.
# Then processes.scn (one OS process per MI) and, where user namespaces are allowed, noshell.scn.
#   REPO_ROOT  estate repository (default: two folders above this package)
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
for d in alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev7 alchemy_objects_v0.8 newshell_llm_v0.1-dev11; do
  [ -d "$P/$d" ] || { echo "FAIL needs packages/$d"; exit 2; }
done
WORK="$(mktemp -d "${TMPDIR:-/tmp}/grid_emu.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
export GRID_EVENTS="$WORK/events.log"
echo "== scenario customer_files.scn"
"$PKG/bin/grid-emulator" "$PKG/examples/customer_files.scn" --quiet | tee "$WORK/out.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL scenario"; exit 1; }
echo "== the events file holds every line, one event per line"
n=$(grep -c ' AUDIT UK-RESIDENT items on non-UK MIs: 0;' "$GRID_EVENTS" || true)
[ "$n" = "1" ] || { echo "FAIL events file"; exit 1; }
echo "== scenario processes.scn: one OS process per MI, Queue Fabric MI to MU"
"$PKG/bin/grid-emulator" "$PKG/examples/processes.scn" --quiet | tee "$WORK/out2.txt" || true
grep -q '^GRID SCENARIO PASS$' "$WORK/out2.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL processes scenario"; exit 1; }
echo "== scenario noshell.scn: the shell refused at run time inside an MI process"
if unshare -rm sh -c 'mount -t tmpfs none /usr/bin' >/dev/null 2>&1; then
  "$PKG/bin/grid-emulator" "$PKG/examples/noshell.scn" --quiet | tee "$WORK/out3.txt" || true
  grep -q '^GRID SCENARIO PASS$' "$WORK/out3.txt" || { echo "FAIL noshell scenario"; exit 1; }
  echo "== scenario newshell_grid.scn: NewShell in every MI, MIs asking each other, a kill and a revive"
  "$PKG/bin/grid-emulator" "$PKG/examples/newshell_grid.scn" --quiet | tee "$WORK/out4.txt" || true
  grep -q '^GRID SCENARIO PASS$' "$WORK/out4.txt" || { tail -80 "$GRID_EVENTS"; echo "FAIL newshell_grid scenario"; exit 1; }
else
  echo "SKIP noshell.scn and newshell_grid.scn: this host does not allow user namespaces (environmental)"
fi
echo "PASS rexxos_grid_emulator v0.1-dev4"
