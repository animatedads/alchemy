#!/bin/sh
# test_cage.sh -- Tom's test, steps 1 and 2, in a real Steel Cage with the machines of this package.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28.
# Needs ALCHEMY_REPO_ROOT. Uses packages/oorexx_steel_cage_v0.1-dev1 unchanged; this package's src goes first (CAGE_FIRST).
# The lines typed are tests/cage/steps12.lines; what the cage must show is tests/cage/steps12.expected.
HERE=$(cd "$(dirname "$0")/.." && pwd)
CAGE_HOME="$ALCHEMY_REPO_ROOT/packages/oorexx_steel_cage_v0.1-dev1"; export CAGE_HOME
[ -d "$CAGE_HOME" ] || { echo "FAIL test_cage: no $CAGE_HOME"; exit 1; }
CAGE_FIRST="$HERE/src"; export CAGE_FIRST
. "$CAGE_HOME/bin/env.sh" || exit 1
T=$(mktemp -d); chmod 777 "$T"
rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/steps12.cage" "$T" < "$HERE/tests/cage/steps12.lines" > "$T/got.txt" 2>&1
if cmp -s "$T/got.txt" "$HERE/tests/cage/steps12.expected"; then
  echo "PASS test_cage: $(grep -c . "$HERE/tests/cage/steps12.lines") lines typed in a Steel Cage, the answers as expected"; rm -rf "$T"; exit 0
fi
echo "FAIL test_cage: the cage showed something else"; diff "$HERE/tests/cage/steps12.expected" "$T/got.txt" | head -40; rm -rf "$T"; exit 1
