#!/bin/bash
# check_reimport.sh (bash) - rebuild the imported vocabulary from nothing in a copy
# of this package and compare it with the shipped wordnet/*_wn.src. They
# must hold the same lines: what is shipped is what reimport.sh makes.
# Needs wordnet/oewn.db and wordnet/lib (see README), so it is not an
# Autobuild test. Exit 0 and PASS only if the two match.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"
[ -e wordnet/oewn.db ] || { echo "NOT RUN no wordnet/oewn.db"; exit 2; }
P=$(pwd); T=$(mktemp -d)
cp -r . "$T/p"; rm -f "$T/p/concepts.words" "$T/p/lexicon.words" "$T/p/rules.words"
ln -sf "$(readlink -f wordnet/oewn.db)" "$T/p/wordnet/oewn.db"
[ -e wordnet/lib ] && ln -sfn "$(readlink -f wordnet/lib)" "$T/p/wordnet/lib"
sh "$T/p/wordnet/reimport.sh" > "$T/reimport.log" 2>&1 || { echo "FAIL reimport:"; tail -5 "$T/reimport.log"; rm -rf "$T"; exit 1; }
bad=0
for f in concepts_wn.src lexicon_wn.src wn_map.words; do
  d=$(diff <(grep -v '^#' "$P/wordnet/$f" | sort -u) <(grep -v '^#' "$T/p/wordnet/$f" | sort -u))
  if [ -n "$d" ]; then echo "FAIL wordnet/$f differs from a fresh import (< shipped, > fresh):"; echo "$d" | head -20; bad=1; fi
done
rm -rf "$T"
[ $bad -eq 0 ] && echo "PASS a fresh import makes the shipped WordNet files"
exit $bad
