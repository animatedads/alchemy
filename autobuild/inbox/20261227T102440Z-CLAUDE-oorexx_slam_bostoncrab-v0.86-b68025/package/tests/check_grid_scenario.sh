#!/bin/sh
# check_grid_scenario.sh - Boston Crab's jobs in the grid emulator, process mode (v0.55).
# Architecture: Tom Dyer. Code: Claude (Fable 5.2). The emulator: the grid chat's rexxos_grid_emulator v0.1-dev8.
#   1. grid/boston_read.scn through grid/run_grid.sh must end GRID SCENARIO PASS: seven MIs, each an OS process
#      with no shell; J1 (20 stories, 2 parts) has a live killed; J2 (3 stories, UK-RESIDENT) has its live frozen and
#      thawed; every story is read through the Storage Fabric; no UK-RESIDENT item on a non-UK MI.
#   2. the readings the grid reports are the ids read_story gives (tests/check_grid_scenario.rex).
# Needs the environment of integration.json. An ooRexx build whose StreamSocket~charOut returns the count written
# cannot run Queue Fabric dev8 (REQ-00009769): there every send fails, and this test says so and fails; set
# BOSTON_GRID_QF_SRC to a Queue Fabric src that build can use.
t=$(mktemp -d)
GRID_EVENTS="$t/events.log"; export GRID_EVENTS
timeout 1100 sh grid/run_grid.sh grid/boston_read.scn --quiet > "$t/out.txt" 2>&1
rc=$?
pkill -9 -f "rexxos_grid_emulator_v0.1-dev8/bin/mi-process.rex" 2>/dev/null
rm -rf /tmp/boston-fabric-*
fails=0
if grep -q '^GRID SCENARIO PASS$' "$t/out.txt" && [ $rc -eq 0 ]; then
  grep '^EXPECT' "$t/out.txt"
  rexx tests/check_grid_scenario.rex "$GRID_EVENTS" || fails=$((fails+1))
else
  fails=$((fails+1))
  grep -v 'MI LOG\|LISTENER refused' "$t/out.txt" | tail -25
  if grep -q 'SOCKET_WRITE_FAILED:READY:' "$t/out.txt" "$GRID_EVENTS" 2>/dev/null; then
    echo "FAIL this ooRexx build's StreamSocket~charOut does not suit Queue Fabric dev8 (REQ-00009769); set BOSTON_GRID_QF_SRC"
  fi
  # v0.84: what each job last did, and when, so that a slow run can be told from one that stopped
  for j in J1 J2; do echo "last events of $j:"; grep "$j" "$GRID_EVENTS" | tail -12 | cut -c1-200; done
  echo "FAIL grid scenario: exit $rc"
fi
rm -rf "$t"
[ $fails -eq 0 ] || exit 1
echo "PASS grid scenario (process mode, a kill and a freeze, Storage Fabric reads, residency; readings equal read_story)"
