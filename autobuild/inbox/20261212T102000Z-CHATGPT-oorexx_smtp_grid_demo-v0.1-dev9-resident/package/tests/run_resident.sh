#!/usr/bin/env bash
# Host only: no shell or files in service class.
set -euo pipefail
: "${REPO_ROOT:?}" "${DEMO_ROOT:?}"
P="$REPO_ROOT/packages"
GRID="$P/rexxos_grid_emulator_v0.1-dev17"
for d in rexxos_grid_emulator_v0.1-dev17 alchemy_rto_core_v0.1-dev6 oorexx_crypto_v0.8.6 runtime_reference_v0.4 oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7 oorexx_queue_fabric_v0.9-dev8 alchemy_objects_v0.8 newshell_llm_v0.1-dev11 oorexx_storage_fabric_v0.1-dev23 single_time_service_v0.10.1; do
  test -d "$P/$d" || { echo "FAIL missing accepted dependency $d"; exit 2; }
done
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export GRID_WORK="$WORK" TMPDIR="$WORK"
export GRID_CLOCK=REAL GRID_SEED=4242
unset GRID_NEGATIVE_CONTROL GRID_REPLAY GRID_INPUTS GRID_KEEP GRID_GATE
export REXX_BIN="${REXX_BIN:-rexx}"
"$REXX_BIN" -v
# No old grid/QF paths inherited from the dev8 tests.
export REXX_PATH="$DEMO_ROOT/resident"
cd "$DEMO_ROOT/resident"
"$REXX_BIN" smoke.rex
run_case() {
  local name="$1" expected="$2"
  export GRID_EVENTS="$WORK/$name.events"
  local rc=0
  "$GRID/bin/grid-emulator" "$DEMO_ROOT/resident/$name.scn" --quiet >"$WORK/$name.stdout" 2>&1 || rc=$?
  cat "$WORK/$name.stdout"
  if [ -f "$GRID_EVENTS" ]; then
    grep -E 'NO-SHELL|SPAWN |KILL SITE|PROMOT|STALE|LOADED|REFUSED|NO ROUTE|REPAIR|SERVICE OBJECTS|SERVICE MAIL:|AUDIT SPLIT|AUDIT UK-RESIDENT|external effect' "$GRID_EVENTS" | tail -120 || true
  fi
  if [ "$expected" = PASS ]; then
    test "$rc" -eq 0
    grep -qx 'GRID SCENARIO PASS' "$WORK/$name.stdout"
    grep -Fq 'NO-SHELL at run time' "$GRID_EVENTS"
    grep -Fq 'SERVICE OBJECTS MAIL: 3 objects, each at 2 lawful sites with the right digest: 3' "$GRID_EVENTS"
    grep -Fq 'AUDIT SPLIT: commits at an epoch older than one already committed: 0' "$GRID_EVENTS"
  else
    test "$rc" -eq 1
    grep -qx 'GRID SCENARIO FAIL' "$WORK/$name.stdout"
    grep -Fq 'external effect r6/smtp-peer.M1 happened 2 times' "$GRID_EVENTS"
  fi
}
run_case site_loss PASS
run_case commit_loss PASS
export GRID_NEGATIVE_CONTROL=redo-uncertain
run_case site_loss FAIL
echo 'SMTP_RESIDENT_SITE_WITNESS PASS (simulated external peer, actual emulator replication and process/site faults)'
