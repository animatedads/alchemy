#!/bin/sh
# compiles, no +0, and the ooRexx pitfalls (Boston Crab, tests/rexx_pitfalls.rex).  ALCHEMY_REPO_ROOT: a clone of animatedads/alchemy
cd "$(dirname "$0")"; bad=0; for f in src/*.cls tools/*.rex tests/*.rex; do [ -f "$f" ] && { rexxc "$f" -s || bad=1; }; done
B=${ALCHEMY_REPO_ROOT:-../..}/packages/oorexx_slam_bostoncrab_v0.87; [ -d "$B" ] || { echo "lint skipped: no Boston Crab"; exit $bad; }
REXX_PATH=$B/tests:$B/src:$REXX_PATH rexx $B/tests/rexx_pitfalls.rex $(ls src/*.cls tools/*.rex tests/*.rex 2>/dev/null) || bad=1; exit $bad
