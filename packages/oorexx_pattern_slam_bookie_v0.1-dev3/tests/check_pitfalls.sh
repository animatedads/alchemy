#!/bin/sh
# check_pitfalls.sh - run the estate's ooRexx pitfall lint (Boston Crab
# rexx_pitfalls.rex, from BOSTONCRAB_TESTS) over every Bookmaker source file.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5), 10 December 2026.
cd "$(dirname "$0")/.." || exit 1
[ -f "$BOSTONCRAB_TESTS/rexx_pitfalls.rex" ] || { echo "FAIL no pitfall lint at BOSTONCRAB_TESTS=$BOSTONCRAB_TESTS"; exit 1; }
rexx "$BOSTONCRAB_TESTS/rexx_pitfalls.rex" *.rex *.cls tests/*.rex
