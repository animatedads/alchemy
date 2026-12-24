#!/bin/bash
# run_tests.sh -- all checks that need ooRexx alone.
cd "$(dirname "$0")"; export REXX_PATH=$PWD${REXX_PATH:+:$REXX_PATH}; bad=0
rexx tests/run.rex || bad=1
rexx tests/horrors.rex || bad=1
rexx tests/tools.rex || bad=1
rexx tests/selectors.rex || bad=1
rexx tests/replay.rex || bad=1
rexx tests/journal.rex || bad=1
rexx tests/faults.rex || bad=1
rexx tests/native.rex || bad=1
P=$ALCHEMY_REPO_ROOT/packages/oorexx_slam_bostoncrab_v0.59/tests/rexx_pitfalls.rex
[ -f "$P" ] && { rexx "$P" *.cls bin/*.rex tests/*.rex || bad=1; }
[ $bad = 0 ] && echo PASS || echo FAIL; exit $bad
