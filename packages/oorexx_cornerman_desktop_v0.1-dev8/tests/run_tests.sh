#!/bin/sh
# The parts with no window. The window itself needs a renderer: see QUALIFICATION.md. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
export DESK="$PWD"
. bin/env.sh
[ "$(id -u)" = 0 ] && export USER_IS_ROOT=1
rexx tests/unit_desk.rex || exit 1
rexx tests/unit_changes.rex || exit 1
rexx tests/unit_service.rex || exit 1
rexx tests/unit_reach.rex || exit 1
rexx tests/unit_opinion.rex || exit 1
for f in src/*.cls cornerman.rex; do rexxc "$f" -s >/dev/null 2>&1 || { echo "FAIL $f does not translate"; exit 1; }; done
echo "PASS every source file translates"
