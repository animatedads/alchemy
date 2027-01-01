#!/bin/sh
# test_cage.sh -- three virtual servers and a desk in a real Steel Cage: the lines of tests/cage/servers.lines, the answers of servers.expected.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. Needs ALCHEMY_REPO_ROOT.
HERE=$(cd "$(dirname "$0")/.." && pwd); P="$ALCHEMY_REPO_ROOT/packages"
CAGE_HOME="$P/oorexx_steel_cage_v0.1-dev10"; CAGE_FIRST="$HERE/src:$P/oorexx_steel_cage_machines_v0.1-dev58/src"; export CAGE_HOME CAGE_FIRST
[ -d "$CAGE_HOME" ] || { echo "FAIL test_cage: no $CAGE_HOME"; exit 1; }
. "$CAGE_HOME/bin/env.sh" || exit 1
T=$(mktemp -d); chmod 777 "$T"
rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/servers.cage" "$T" < "$HERE/tests/cage/servers.lines" > "$T/got.txt" 2>&1
if [ "$1" = save ]; then cp "$T/got.txt" "$HERE/tests/cage/servers.expected"; echo "saved: read it before you trust it"; rm -rf "$T"; exit 0; fi
if cmp -s "$T/got.txt" "$HERE/tests/cage/servers.expected"; then echo "PASS test_cage: $(grep -c . "$HERE/tests/cage/servers.lines") lines typed in a Steel Cage, the answers as expected"; rm -rf "$T"; exit 0; fi
echo "FAIL test_cage: the cage showed something else"; diff "$HERE/tests/cage/servers.expected" "$T/got.txt" | head -40; rm -rf "$T"; exit 1
