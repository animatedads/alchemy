#!/bin/sh
# test_cage.sh -- the machines of this package in a real Steel Cage.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-28 and 2026-12-29.
# Needs ALCHEMY_REPO_ROOT. Uses packages/oorexx_steel_cage_v0.1-dev5 unchanged; this package's src goes first (CAGE_FIRST).
#   steps12  Tom's test, steps 1 and 2: a server from the cloud, used from a PC behind the router
#   mac      an Apple machine and an AIX machine beside the Linux and Windows machines
#   remote   PowerShell remoting and a session between two Windows machines, by name; the cable cut and mended
#   names    the names on the drawing, from a Linux, an Apple, an AIX and a Windows machine (needs the cage's own cards, v0.1-dev5)
# For each: the lines typed are tests/cage/NAME.lines; what the cage must show is tests/cage/NAME.expected.
HERE=$(cd "$(dirname "$0")/.." && pwd)
CAGE_HOME="$ALCHEMY_REPO_ROOT/packages/oorexx_steel_cage_v0.1-dev5"; export CAGE_HOME
[ -d "$CAGE_HOME" ] || { echo "FAIL test_cage: no $CAGE_HOME"; exit 1; }
CAGE_FIRST="$HERE/src"; export CAGE_FIRST
. "$CAGE_HOME/bin/env.sh" || exit 1
bad=0
for name in steps12 mac names remote; do
  T=$(mktemp -d); chmod 777 "$T"
  rexx "$CAGE_HOME/bin/console.rex" "$HERE/tests/cage/$name.cage" "$T" < "$HERE/tests/cage/$name.lines" > "$T/got.txt" 2>&1
  if cmp -s "$T/got.txt" "$HERE/tests/cage/$name.expected"; then
    echo "PASS test_cage $name: $(grep -c . "$HERE/tests/cage/$name.lines") lines typed in a Steel Cage, the answers as expected"
  else
    echo "FAIL test_cage $name: the cage showed something else"; diff "$HERE/tests/cage/$name.expected" "$T/got.txt" | head -40; bad=1
  fi
  rm -rf "$T"
done
exit $bad
