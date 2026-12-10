#!/usr/bin/env bash
# Architecture Tom Dyer; independent qualification ChatGPT.
# Host launcher, not code executed by the application MI.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${REPO_ROOT:?accepted estate checkout required}"
EMU="$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev11"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log" GRID_SEED=31415 GRID_TIMEOUT=600
# The grid owner's fixture is reused, not another router. Verify exact Git source bytes.
echo '066ac36898ed7a4860e9ea1b9740ac12b6c3e03d  examples/service_relay.scn' | (cd "$EMU"; while read -r expected path; do test "$(git hash-object "$path")" = "$expected"; done)
{ printf 'MODE processes\n'; cat "$EMU/examples/service_relay.scn"; } > "$WORK/service_relay_processes.scn"
cp "$EMU/examples/LedgerService.cls" "$EMU/examples/ledger_requests.txt" "$WORK/"
set +e
timeout -k 10 630 "$EMU/bin/grid-emulator" "$WORK/service_relay_processes.scn" --quiet > "$WORK/scenario.log" 2>&1
rc=$?
set -e
cat "$WORK/scenario.log"
test "$rc" = 0
grep -Fx 'GRID SCENARIO PASS' "$WORK/scenario.log"
grep -F 'crypto provider foreign.openssl.crypto' "$GRID_EVENTS"
for mi in MI1 MI2 MI3; do grep -F "SPAWN $mi incarnation 1: OS process" "$GRID_EVENTS"; done
bash "$ROOT/tests/check_relay_audit.sh" "$GRID_EVENTS"
