#!/bin/sh
# check_reading.sh - readings as objects and JSON (v0.43): the realiser's
# markers change no text; and every story's reading survives a JSON round
# trip with concepts by name. (v0.46: each story's reading.json is compared
# with its baseline in tests/run_stories.sh.) v0.47: tests/check_reading_id.rex.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
ds=""
for d in . story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby2 story_access story_barnaby3 story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon story_ledger; do
  [ "$d" = . ] || cp concepts.words lexicon.words rules.words $d/
  ds="$ds $d"
done
fails=0
rexx tests/check_marking.rex $ds || fails=$((fails+1))
rexx tests/check_reading.rex $ds || fails=$((fails+1))
# v0.47: the reading's id, references across readings, links and things in
# the world; then reading_view's links view on what that test wrote
mkdir -p story2/out
rexx tests/check_reading_id.rex . story2 story2/out/reading_links.json || fails=$((fails+1))
got=$(rexx reading_view.rex story2/out/reading_links.json links | head -1)
case "$got" in
  "denotes E"*" -> wikidata:Q1 (candidate, by check_reading_id, 0.7)") echo "reading_view links: $got" ;;
  *) echo "FAIL reading_view links gave: $got"; fails=$((fails+1)) ;;
esac
[ $fails -eq 0 ] && echo "PASS readings" && exit 0
echo "FAIL readings: $fails"
exit 1
