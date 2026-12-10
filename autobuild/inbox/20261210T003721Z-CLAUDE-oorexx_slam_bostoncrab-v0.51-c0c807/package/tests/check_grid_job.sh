#!/bin/sh
# check_grid_job.sh - Boston Crab as a grid job (v0.51).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#   1. grid/stories_any.data and grid/stories_uk.data match the story folders
#      (grid/make_story_data.rex made again into a temporary folder);
#   2. every story handed to BostonReadJob as data reads to the id that
#      read_story's Reader~readFile gives from its folder;
#   3. a story changed by one word in the data no longer matches.
# Needs the environment of integration.json.
set -e
fails=0
rexx compile.rex . > /dev/null
t=$(mktemp -d)
ANY=". story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon"
UK="story_access story_barnaby2 story_barnaby3"
rexx grid/make_story_data.rex "$t/any.data" $ANY > /dev/null
rexx grid/make_story_data.rex "$t/uk.data" $UK > /dev/null
cmp -s "$t/any.data" grid/stories_any.data || { echo "FAIL grid/stories_any.data is stale: rexx grid/make_story_data.rex grid/stories_any.data $ANY"; fails=$((fails+1)); }
cmp -s "$t/uk.data" grid/stories_uk.data || { echo "FAIL grid/stories_uk.data is stale"; fails=$((fails+1)); }
rexx tests/check_grid_job.rex grid/stories_any.data || fails=$((fails+1))
rexx tests/check_grid_job.rex grid/stories_uk.data || fails=$((fails+1))
sed '0,/^Barnaby/s/^Barnaby/Sal/' grid/stories_uk.data > "$t/changed.data"
if rexx tests/check_grid_job.rex "$t/changed.data" > "$t/out.txt" 2>&1; then
  echo "FAIL a story changed in the data still matched"; fails=$((fails+1))
else
  echo "refused, as it should: $(grep '^FAIL' "$t/out.txt" | head -1 | cut -c1-60)..."
fi
rm -rf "$t"
if [ $fails -gt 0 ]; then echo "FAIL grid job: $fails"; exit 1; fi
echo "PASS grid job (data current, 23 stories equal read_story, a changed story caught)"
