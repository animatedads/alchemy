#!/bin/sh
# check_wn_map.sh - every concept wordnet/wn_map.words says was imported must
# exist in concepts_wn.src or concepts.src. A stale map makes an import that
# runs before compile.rex write references to concepts that are not there
# (v0.18 shipped the v0.17 map: "unknown concept ^drone").
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
cut -d'|' -f1 concepts.src wordnet/concepts_wn.src | grep -v '^#' | sort -u > /tmp/wnmap_have.$$
cut -d'|' -f2 wordnet/wn_map.words | sort -u > /tmp/wnmap_need.$$
missing=$(comm -13 /tmp/wnmap_have.$$ /tmp/wnmap_need.$$)
rm -f /tmp/wnmap_have.$$ /tmp/wnmap_need.$$
if [ -n "$missing" ]; then echo "FAIL wn_map.words names concepts not defined:"; echo "$missing" | head -20; exit 1; fi
# v0.50: wn_ili.words (wordnet/build_ili.rex) covers wn_map.words: each
# synset has an ILI line or is listed as having none in the source, and the
# file names no synset the map does not have.
cut -d'|' -f1 wordnet/wn_map.words | sort -u > /tmp/wnili_map.$$
{ grep -v '^#' wordnet/wn_ili.words | cut -d'|' -f1; grep '^# no ILI in the source:' wordnet/wn_ili.words | cut -d: -f2 | tr ' ' '\n'; } | grep -v '^$' | sort -u > /tmp/wnili_have.$$
uncovered=$(comm -23 /tmp/wnili_map.$$ /tmp/wnili_have.$$)
extra=$(comm -13 /tmp/wnili_map.$$ /tmp/wnili_have.$$)
rm -f /tmp/wnili_map.$$ /tmp/wnili_have.$$
if [ -n "$uncovered" ]; then echo "FAIL wn_ili.words is stale (rexx wordnet/build_ili.rex <oewn json>): no line for"; echo "$uncovered" | head -10; exit 1; fi
if [ -n "$extra" ]; then echo "FAIL wn_ili.words names synsets wn_map.words does not have:"; echo "$extra" | head -10; exit 1; fi
echo "PASS wn_map.words matches the concept files, and wn_ili.words covers it"
