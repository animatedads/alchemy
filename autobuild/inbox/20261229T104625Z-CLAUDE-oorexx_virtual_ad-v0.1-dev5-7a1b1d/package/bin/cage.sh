#!/bin/sh
# cage.sh MODEL-OR-MATCH - a Steel Cage with a virtual AD, sealed. Architecture: Tom Dyer. Claude (Opus 5.6)
AD_HOME=$(cd "$(dirname "$0")/.." && pwd); export AD_HOME; . "$AD_HOME/bin/env.sh"
exec sh "$CAGE_HOME/bin/cage.sh" "$1"
