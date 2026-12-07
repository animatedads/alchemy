#!/bin/sh
set -eu
: "${BC_ROOT:?Boston v0.40 source root required}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/wordnet"
for file in concepts.src lexicon.src lexicon_uk.src rules.src; do
    cp "$BC_ROOT/$file" "$tmp/$file"
done
for file in concepts_wn.src lexicon_wn.src wn_map.words; do
    cp "$BC_ROOT/wordnet/$file" "$tmp/wordnet/$file"
done
cat tests/graph-fixture/concepts-add.src >> "$tmp/wordnet/concepts_wn.src"
cat tests/graph-fixture/map-add.words >> "$tmp/wordnet/wn_map.words"
cp tests/graph-fixture/projection-*.txt data/graph-topics.txt "$tmp/"
rexx "$BC_ROOT/compile.rex" "$tmp"
rexx tests/qualify_graph.rex "$tmp"
