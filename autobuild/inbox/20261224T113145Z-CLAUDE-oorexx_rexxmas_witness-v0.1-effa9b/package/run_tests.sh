#!/bin/bash
# run_tests.sh -- needs ooRexx and ALCHEMY_REPO_ROOT; uses gcc and clang if there.
cd "$(dirname "$0")"; bad=0; R=${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT}/packages
export REXX_PATH=$PWD:$R/oorexx_logging_v0.7/src${REXX_PATH:+:$REXX_PATH}
rexx tests/test_witness.rex || bad=1
P=$R/oorexx_slam_bostoncrab_v0.59/tests/rexx_pitfalls.rex
[ -f "$P" ] && { rexx "$P" *.cls *.rex adapters/*.rex tests/*.rex tests/fake/src/*.cls || bad=1; }
[ $bad = 0 ] && echo PASS || echo FAIL; exit $bad
