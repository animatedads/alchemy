#!/bin/sh
set -eu
: "${BC43_ROOT:?}" "${UTTERANCE_ROOT:?}" "${ALCHEMY_OBJECTS_ROOT:?}" "${CRYPTO_ROOT:?}" "${REASONED_ROOT:?}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/wordnet"
for file in concepts.src lexicon.src lexicon_uk.src rules.src; do
  cp "$BC43_ROOT/$file" "$tmp/$file"
done
for file in concepts_wn.src lexicon_wn.src wn_map.words; do
  cp "$BC43_ROOT/wordnet/$file" "$tmp/wordnet/$file"
done
# v0.43 did not change v0.42's WordNet source concepts or map.
cat tests/graph42-fixture/concepts-add.src >> "$tmp/wordnet/concepts_wn.src"
cat tests/graph42-fixture/map-add.words >> "$tmp/wordnet/wn_map.words"
cp tests/graph-fixture/projection-*.txt data/graph-topics.txt "$tmp/"
export REXX_PATH="$PWD:$BC43_ROOT:$UTTERANCE_ROOT/src:$ALCHEMY_OBJECTS_ROOT/src:$CRYPTO_ROOT/src:$REASONED_ROOT/src"
export PATH="$REXX_PATH:$PATH"
rexx "$BC43_ROOT/compile.rex" "$tmp"
rexx tests/qualify_graph.rex "$tmp"
rexx tests/qualify_utterance.rex "$tmp"
rexx tests/qualify_segments.rex "$tmp"
rexx tests/qualify_reading.rex "$tmp" "$BC43_ROOT/story_typhoon/story.txt"
