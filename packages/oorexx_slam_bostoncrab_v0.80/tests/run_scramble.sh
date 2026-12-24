#!/bin/sh
# run_scramble.sh - the gloss-scramble test on every kind of story: plain
# narration, the quiz story, counting, witness statements and orders. It
# proves reasoning never reads a gloss.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
fails=0
for s in . story7 story8a story9 story10 story_mara story_barnaby2 story_access story_barnaby3 story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon tests/scramble_money story_ledger orders/light_brigade orders/light_brigade_map orders/harbour orders/harbour_names orders/harbour_uk orders/slam450_gaps orders/slam450_race orders/slam450_red orders/slam450_v097 orders/slam450_race2 orders/slam450_v098 orders/fetch orders/fetch2 orders/tenerife; do
  if rexx scramble_test.rex 42 $s | tail -1 | grep -q '^PASS'; then echo "PASS scramble $s"
  else echo "FAIL scramble $s"; fails=$((fails+1)); fi
done
exit $fails
