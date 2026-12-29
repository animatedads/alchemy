#!/bin/sh
# cage.sh MODEL-OR-MATCH - a Steel Cage for a person at a keyboard, sealed.  Architecture: Tom Dyer.  Claude (Opus 5.6)
CAGE_HOME=$(cd "$(dirname "$0")/.." && pwd); export CAGE_HOME; . "$CAGE_HOME/bin/env.sh"
F=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); T=$(mktemp -d); chmod 777 "$T"
sh "$CAGE_HOME/bin/sealed.sh" rexx "$CAGE_HOME/bin/console.rex" "$F" "$T"; E=$?; rm -rf "$T"; exit $E
