#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${TOPIC_FOLLOWER_ROOT:?Supply path to published Topic Follower dev3}"
: "${BC_ROOT:?Supply path to published Boston Crab v0.40}"
export REXX_PATH="$PWD/src:$TOPIC_FOLLOWER_ROOT:$BC_ROOT:$BC_ROOT/tests"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/wordnet"
for file in concepts.src lexicon.src lexicon_uk.src rules.src; do
    cp "$BC_ROOT/$file" "$tmp/$file"
done
for file in concepts_wn.src lexicon_wn.src wn_map.words; do
    cp "$BC_ROOT/wordnet/$file" "$tmp/wordnet/$file"
done
rexx "$BC_ROOT/compile.rex" "$tmp"
export BC_COMPILED_ROOT="$tmp"
rexx tests/test_boston40.rex
