#!/bin/sh
# The parts with no window. The window itself needs a renderer: see QUALIFICATION.md. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.." || exit 1
export DESK="$PWD"
. bin/env.sh
[ "$(id -u)" = 0 ] && export USER_IS_ROOT=1
# the version, the place it is published to and the classes agree (dev10 was refused once because they did not)
V=$(sed -n 's/^ *"version": "\(.*\)",*$/\1/p' integration.json | head -1)
grep -q "\"packages/oorexx_cornerman_desktop_v$V\"" integration.json || { echo "FAIL integration.json publishes to another version than $V"; exit 1; }
grep -L "module_version \"$V\"" src/*.cls | grep . && { echo "FAIL a class names another version than $V"; exit 1; }
echo "PASS version $V everywhere"
rexx tests/unit_desk.rex || exit 1
rexx tests/unit_changes.rex || exit 1
rexx tests/unit_service.rex || exit 1
rexx tests/unit_reach.rex || exit 1
rexx tests/unit_opinion.rex || exit 1
rexx tests/unit_branches.rex || exit 1
rexx tests/unit_browser.rex || exit 1
rexx tests/unit_tasks.rex || exit 1
rexx tests/unit_searches.rex || exit 1
rexx tests/unit_starts.rex || exit 1
rexx tests/unit_decide.rex || exit 1
rexx tests/unit_cases.rex || exit 1
rexx tests/unit_cages.rex || exit 1
rexx tests/unit_brand.rex || exit 1
rexx tests/unit_matters.rex || exit 1
rexx tests/unit_rules.rex || exit 1
rexx tests/unit_names.rex || exit 1
for f in src/*.cls cornerman.rex; do rexxc "$f" -s >/dev/null 2>&1 || { echo "FAIL $f does not translate"; exit 1; }; done
echo "PASS every source file translates"
