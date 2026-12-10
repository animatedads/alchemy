#!/bin/sh
# check_grid_service.sh - Boston Crab as a resident service in the grid emulator (v0.56).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5). The emulator: the grid chat's rexxos_grid_emulator v0.1-dev9
# (resident services), BOSTON_GRID_EMU or packages/rexxos_grid_emulator_v0.1-dev9.
#   1. grid/boston_requests.txt is current (grid/make_service_requests.rex from grid/stories_any.data);
#   2. grid/boston_service.scn through grid/run_grid.sh ends GRID SCENARIO PASS: SVC.BOSTON answers 32 requests in
#      order while its live MI is killed after r9 is journalled and its site destroyed after r20 has run; every
#      reply and the state after it equal a fresh BostonReaderService given the same requests outside the grid;
#   3. the replies the grid logged are the ids read_story gives (tests/check_grid_service.rex).
# Needs the environment of integration.json; in a sandbox whose ooRexx build's charOut returns the count written,
# BOSTON_GRID_QF_SRC as for check_grid_scenario.sh.
: "${BOSTON_GRID_EMU:=$ALCHEMY_REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev9}"; export BOSTON_GRID_EMU
[ -d "$BOSTON_GRID_EMU" ] || { echo "FAIL needs the grid emulator with services: $BOSTON_GRID_EMU"; exit 1; }
t=$(mktemp -d)
fails=0
rexx compile.rex . > /dev/null
rexx grid/make_service_requests.rex grid/stories_any.data "$t/req.txt" > /dev/null
cmp -s "$t/req.txt" grid/boston_requests.txt || { echo "FAIL grid/boston_requests.txt is stale: rexx grid/make_service_requests.rex grid/stories_any.data grid/boston_requests.txt"; fails=$((fails+1)); }
GRID_EVENTS="$t/events.log"; export GRID_EVENTS
timeout 800 sh grid/run_grid.sh grid/boston_service.scn --quiet > "$t/out.txt" 2>&1
rc=$?
pkill -9 -f "$(basename "$BOSTON_GRID_EMU")/bin/mi-process.rex" 2>/dev/null
rm -rf /tmp/boston-fabric-*
if grep -q '^GRID SCENARIO PASS$' "$t/out.txt" && [ $rc -eq 0 ]; then
  grep '^EXPECT' "$t/out.txt"
  rexx tests/check_grid_service.rex "$GRID_EVENTS" || fails=$((fails+1))
else
  fails=$((fails+1))
  grep -v 'MI LOG\|LISTENER refused' "$t/out.txt" | tail -25
  echo "FAIL grid service: exit $rc"
fi
rm -rf "$t"
[ $fails -eq 0 ] || exit 1
echo "PASS grid service (SVC.BOSTON: 32 requests through a kill and a site destroyed; replies and state equal the reference and read_story)"
