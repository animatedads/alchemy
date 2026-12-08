#!/bin/sh
# run_stories.sh - compile, read every story, answer the quizzes, and compare
# with the expected outputs in tests/expected. Any difference fails.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
fails=0
for d in . story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby2 story_access story_barnaby3 story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon; do
  [ "$d" = . ] || cp concepts.words lexicon.words rules.words $d/
  rexx read_story.rex $d $d/out > /dev/null || { echo "FAIL $d: read_story stopped"; fails=$((fails+1)); continue; }
  if [ -f $d/questions.txt ]; then rexx qa.rex $d > /dev/null || { echo "FAIL $d: qa stopped"; fails=$((fails+1)); }; fi
  e=tests/expected/$d
  for f in realised.txt findings.txt unread.txt answers.txt; do
    # a story with no expected output is a failure, not a pass (v0.36:
    # a new story without its baseline passed silently)
    if [ ! -f $e/$f ]; then
      [ $f = answers.txt ] && continue
      echo "FAIL $d/$f: no expected output in $e"; fails=$((fails+1)); continue
    fi
    if cmp -s $e/$f $d/out/$f; then :; else echo "FAIL $d/$f"; diff $e/$f $d/out/$f | head -10; fails=$((fails+1)); fi
  done
  echo "read $d"
done
[ $fails -eq 0 ] && echo "PASS all stories" 
exit $fails
