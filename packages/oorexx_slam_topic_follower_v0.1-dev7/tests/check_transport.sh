#!/bin/sh
set -eu
: "${BC43_ROOT:?}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/wordnet"
for f in concepts.src lexicon.src lexicon_uk.src rules.src; do cp "$BC43_ROOT/$f" "$tmp/$f"; done
for f in concepts_wn.src lexicon_wn.src wn_map.words; do cp "$BC43_ROOT/wordnet/$f" "$tmp/wordnet/$f"; done
cat tests/graph-transport-fixture/concepts-add.src >> "$tmp/wordnet/concepts_wn.src"
cat tests/graph-transport-fixture/map-add.words >> "$tmp/wordnet/wn_map.words"
cp tests/graph-transport-fixture/projection-*.txt "$tmp/"
cp data/graph-topics-transport-industry.txt "$tmp/graph-topics.txt"
export REXX_PATH="$PWD:$BC43_ROOT"
rexx "$BC43_ROOT/compile.rex" "$tmp"
rexx tests/qualify_transport.rex "$tmp"
