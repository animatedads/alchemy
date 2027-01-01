# env.sh - REXX_PATH for the cage builder: source it with CC_HOME set.  Architecture: Tom Dyer.  Claude (Opus 5.6)
# first.txt has what must be found before the cage's own versions; the rest comes from the cage's bin/env.sh.
# CAGE_MORE = folders of your own (a:b) with machines, searched first.  CAGE_CARDS = folders with your own .card files.
: "${ALCHEMY_REPO_ROOT:=$(cd "$CC_HOME/../.." && pwd)}"; Q=$ALCHEMY_REPO_ROOT/packages; CAGE_FIRST=$CC_HOME/src${CAGE_MORE:+:$CAGE_MORE}
while read -r d; do [ -d "$Q/$d" ] || { echo "cage builder: missing $Q/$d" >&2; exit 1; }; CAGE_FIRST=$CAGE_FIRST:$Q/$d; done < "$CC_HOME/bin/first.txt"
: "${CAGE_HOME:=$Q/oorexx_steel_cage_v0.1-dev11}"; [ -d "$CAGE_HOME" ] || { echo "cage builder: missing $CAGE_HOME" >&2; exit 1; }
LD_LIBRARY_PATH=$Q/oorexx_foreign_runtime_v0.22.6/build:$Q/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export ALCHEMY_REPO_ROOT CAGE_FIRST CAGE_HOME LD_LIBRARY_PATH; . "$CAGE_HOME/bin/env.sh"
# last.txt: what the browser of a cage needs (dev12), after all else, so that its own copies of shared files never come first
while read -r d; do [ -d "$Q/$d" ] || { echo "cage builder: missing $Q/$d" >&2; exit 1; }; REXX_PATH=$REXX_PATH:$Q/$d; done < "$CC_HOME/bin/last.txt"; export REXX_PATH
