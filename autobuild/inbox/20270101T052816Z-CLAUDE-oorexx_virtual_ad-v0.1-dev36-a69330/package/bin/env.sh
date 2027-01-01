# env.sh - REXX_PATH for a Steel Cage with a virtual AD in it. Source it with AD_HOME set.
# Architecture: Tom Dyer. Claude (Opus 5.6). first.txt: what must be found before the cage's own versions.
: "${ALCHEMY_REPO_ROOT:=$(cd "$AD_HOME/../.." && pwd)}"; Q=$ALCHEMY_REPO_ROOT/packages; CAGE_FIRST=$AD_HOME/src
while read -r d; do [ -d "$Q/$d" ] || { echo "virtual AD: missing $Q/$d" >&2; exit 1; }; CAGE_FIRST=$CAGE_FIRST:$Q/$d; done < "$AD_HOME/bin/first.txt"
CAGE_HOME=$Q/oorexx_steel_cage_v0.1-dev8
LD_LIBRARY_PATH=$Q/oorexx_foreign_runtime_v0.22.6/build:$Q/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
export ALCHEMY_REPO_ROOT CAGE_FIRST CAGE_HOME LD_LIBRARY_PATH
