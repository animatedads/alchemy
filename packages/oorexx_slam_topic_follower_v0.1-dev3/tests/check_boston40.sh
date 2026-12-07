#!/bin/sh
# Keep compiled graph artifacts out of the immutable source package.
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
rexx "$BC_ROOT/compile.rex" "$tmp"
export BC_COMPILED_ROOT="$tmp"
rexx tests/qualify_boston40.rex
