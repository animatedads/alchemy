#!/bin/sh
# check_reading.sh - readings as objects and JSON (v0.43): the realiser's
# markers change no text; every story's reading survives a JSON round trip
# with concepts by name; and story_typhoon's reading.json is as expected
# (its "version" line aside).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
ds=""
for d in . story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby2 story_access story_barnaby3 story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon; do
  [ "$d" = . ] || cp concepts.words lexicon.words rules.words $d/
  ds="$ds $d"
done
fails=0
rexx tests/check_marking.rex $ds || fails=$((fails+1))
rexx tests/check_reading.rex $ds || fails=$((fails+1))
rexx read_story.rex story_typhoon story_typhoon/out > /dev/null || fails=$((fails+1))
if grep -v '"version"' story_typhoon/out/reading.json | diff - tests/expected/story_typhoon/reading.json > /dev/null; then
  echo "PASS story_typhoon/reading.json"
else
  echo "FAIL story_typhoon/reading.json"
  grep -v '"version"' story_typhoon/out/reading.json | diff - tests/expected/story_typhoon/reading.json | head -20
  fails=$((fails+1))
fi
[ $fails -eq 0 ] && echo "PASS readings" && exit 0
echo "FAIL readings: $fails"
exit 1
