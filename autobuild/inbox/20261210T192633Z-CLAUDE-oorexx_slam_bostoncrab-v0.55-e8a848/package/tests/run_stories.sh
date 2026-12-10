#!/bin/sh
# run_stories.sh - compile, read every story, answer the quizzes, and compare
# with the expected outputs in tests/expected. Any difference fails.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
rexx compile.rex . > /dev/null || exit 1
fails=0
for d in . story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby2 story_access story_barnaby3 story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon story_ledger; do
  [ "$d" = . ] || cp concepts.words lexicon.words rules.words $d/
  rexx read_story.rex $d $d/out > /dev/null || { echo "FAIL $d: read_story stopped"; fails=$((fails+1)); continue; }
  if [ -f $d/questions.txt ]; then rexx qa.rex $d > /dev/null || { echo "FAIL $d: qa stopped"; fails=$((fails+1)); }; fi
  e=tests/expected/$d
  # v0.46: the reading is compared whole, as reading.json (its version
  # line aside); the quiz answers as answers.txt. A story with no expected
  # reading is a failure, not a pass (v0.36). v0.47: the id and the build
  # change with every version, and the vocabulary with every import, so
  # they are set aside too; tests/check_reading_id.rex checks them.
  if [ ! -f $e/reading.json ]; then
    echo "FAIL $d/reading.json: no expected output in $e"; fails=$((fails+1))
  else
    # what is left is still JSON: the comma after "package" goes with the
    # lines after it (v0.47; in v0.46 the expected readings did not parse)
    sed -e '/^   "id": "sha256:/d' -e '/^      "build": /d' -e '/^      "vocabulary": /d' -e '/^      "version": /d' \
        -e 's/^\(      "package": "oorexx_slam_bostoncrab"\),$/\1/' $d/out/reading.json > $d/out/reading.cmp
    if cmp -s $e/reading.json $d/out/reading.cmp; then :; else
      echo "FAIL $d/reading.json"
      for v in said unread findings; do
        rexx reading_view.rex $e/reading.json $v > $d/out/expected.$v
        rexx reading_view.rex $d/out/reading.json $v > $d/out/got.$v
        cmp -s $d/out/expected.$v $d/out/got.$v || { echo "  $v:"; diff $d/out/expected.$v $d/out/got.$v | head -8; }
      done
      diff $e/reading.json $d/out/reading.cmp | head -10
      fails=$((fails+1))
    fi
  fi
  if [ -f $e/answers.txt ]; then
    if cmp -s $e/answers.txt $d/out/answers.txt; then :; else echo "FAIL $d/answers.txt"; diff $e/answers.txt $d/out/answers.txt | head -10; fails=$((fails+1)); fi
  fi
  echo "read $d"
done
[ $fails -eq 0 ] && echo "PASS all stories" 
exit $fails
