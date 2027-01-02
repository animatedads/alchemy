#!/bin/sh
# reimport.sh - rebuild the imported vocabulary from WordNet for every story, in order
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
# A failed compile now stops the import (before v0.29 it was hidden, and the
# imports ran on whatever lexicon.words the last full compile had left).
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"; export ALCHEMY_REPO_ROOT
. wordnet/env.sh
: > wordnet/concepts_wn.src; : > wordnet/lexicon_wn.src; : > wordnet/wn_map.words
# before-import: class lines and Ukrainian words whose concepts come from
# WordNet wait for a later compile (v0.29); anything else unknown stops here
rexx compile.rex . before-import >/dev/null || { echo 'reimport: compile before import failed'; rexx compile.rex . before-import; exit 1; }
for f in story.txt story2/story.txt story3/story.txt story4/story.txt story5/story.txt \
         story6/story.txt story4b/story.txt story1b/story.txt story7/story.txt \
         story7/qa_vocab.txt story8/story.txt story8a/story.txt story9/story.txt story10/story.txt \
         testimony_cases/*/story.txt qa_cases/*/story.txt orders/*/story.txt orders/order_vocab.txt \
         story_barnaby/story.txt story_barnaby2/story.txt story_access/story.txt story_barnaby3/story.txt story_barnaby4/story.txt story_pippa/story.txt story_rosie/story.txt story_gorgon/story.txt observations/words.txt story_typhoon/story.txt observations/topic_vocab.txt wordnet/common_words.txt; do
  printf '%-22s' $f; rexx wordnet/wn_import.rex $f | head -1
  rexx compile.rex . before-import >/dev/null || { echo "reimport: compile after $f failed"; exit 1; }
done
# v0.110: the OEWN ids of our own concepts
rexx wordnet/hand_ids.rex wordnet || { echo 'reimport: hand_ids failed'; exit 1; }
# the last compile is strict: every class member and Ukrainian word resolves
rexx compile.rex . || { echo 'reimport: final compile failed'; exit 1; }
