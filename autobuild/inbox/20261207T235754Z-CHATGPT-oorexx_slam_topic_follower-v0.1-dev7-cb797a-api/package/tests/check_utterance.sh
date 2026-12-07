#!/bin/sh
set -eu
: "${BC42_ROOT:?}" "${UTTERANCE_ROOT:?}" "${ALCHEMY_OBJECTS_ROOT:?}" "${CRYPTO_ROOT:?}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/wordnet"
for file in concepts.src lexicon.src lexicon_uk.src rules.src; do
  cp "$BC42_ROOT/$file" "$tmp/$file"
done
for file in concepts_wn.src lexicon_wn.src wn_map.words; do
  cp "$BC42_ROOT/wordnet/$file" "$tmp/wordnet/$file"
done
cat tests/graph42-fixture/concepts-add.src >> "$tmp/wordnet/concepts_wn.src"
cat tests/graph42-fixture/map-add.words >> "$tmp/wordnet/wn_map.words"
cp tests/graph-fixture/projection-*.txt data/graph-topics.txt "$tmp/"
export REXX_PATH="$PWD:$BC42_ROOT:$UTTERANCE_ROOT/src:$ALCHEMY_OBJECTS_ROOT/src:$CRYPTO_ROOT/src"
export PATH="$REXX_PATH:$PATH"
rexx "$BC42_ROOT/compile.rex" "$tmp"
rexx tests/qualify_graph.rex "$tmp"
rexx tests/qualify_utterance.rex "$tmp"
BC_ROOT="$BC42_ROOT" BC_COMPILED_ROOT="$tmp" rexx tests/qualify_boston40.rex
