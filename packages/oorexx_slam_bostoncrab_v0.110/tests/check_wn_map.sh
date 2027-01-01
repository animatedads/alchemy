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
# v0.85: an ordinary word has its ordinary meaning. Capitals sorted first in the
# WordNet file, so "ice" was ICE, an internal-combustion engine, "bin" a bank
# identification number and "doctor" a Doctor of the Church (load_sql.rex).
for pair in ice:ice bin:bin mat:mat chin:chin damp:damp doctor:doctor justice:justice defense:defense era:era whale:whale lettuce:lettuce; do
  w=${pair%%:*}; c=${pair##*:}
  grep -q "^$w|noun|^$c|" wordnet/lexicon_wn.src || { echo "FAIL the noun $w is not ^$c: $(grep "^$w|noun|" wordnet/lexicon_wn.src)"; exit 1; }
done
# v0.91: the senses chosen by hand, by id and not by the name of the concept
grep -v '^#' tests/everyday_senses.txt | while IFS='|' read -r w p id gloss; do
  c=$(cat lexicon.src wordnet/lexicon_wn.src | grep -m1 "^$w|$p|" | cut -d'|' -f3 | tr -d '^')
  grep -q "^$id|$c\$" wordnet/wn_map.words || { echo "FAIL $w ($p) is ^$c, not $id: $gloss"; exit 1; }
done || exit 1
# v0.92: the senses chosen by context, by id
grep -v '^#' tests/context_senses.txt | while IFS='|' read -r w id need gloss; do
  case "$need" in of=*) ;; *) continue ;; esac
  c=$(awk -F'|' -v w="$w" -v n="$need" '$1==w && $2=="adj" && $4==n {sub(/^\^/,"",$3); print $3; exit}' wordnet/lexicon_wn.src)
  [ -n "$c" ] && [ "$(awk -F'|' -v i="$id" '$1==i {print $2; exit}' wordnet/wn_map.words)" = "$c" ] || { echo "FAIL $w with $need is ^$c, not $id: $gloss"; exit 1; }
done || exit 1
# v0.93: a verb's senses by what it is done to: word|chosen id|first id|class
name_of() { awk -F'|' -v i="$1" '$1==i {print $2; exit}' wordnet/wn_map.words; }
grep -v '^#' tests/context_senses.txt | while IFS='|' read -r w id first cls gloss; do
  case "$id" in *-v) ;; *) continue ;; esac
  a=$(name_of "$id"); d=$(name_of "$first"); [ -n "$first" ] || d=$w      # our own verb: its concept has its name
  [ -n "$a" ] && [ -n "$d" ] && awk -F'|' -v k="^$d+" -v a="^$a" -v c="on=$cls" 'index($1,k)==1 && $2=="phrasal" && $3==a && index($4,c)==1 {f=1} END{exit !f}' lexicon.src || { echo "FAIL $w with $cls: no line from $first to $id: $gloss"; exit 1; }
done || exit 1
# v0.110: our own concepts have the ids of hand_ids.src
grep -v '^#' wordnet/hand_ids.src | while IFS='|' read -r c id gloss; do
  grep -q "^$id|$c\$" wordnet/wn_map.words || { echo "FAIL $c has no $id in wn_map.words (wordnet/hand_ids.rex): $gloss"; exit 1; }
done || exit 1
echo "PASS wn_map.words matches the concept files, and wn_ili.words covers it"
