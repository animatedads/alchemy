#!/bin/sh
# check_before_import.sh - the first compile of a WordNet re-import, with the
# WordNet files empty, must work. Before v0.29 it failed on class lines such
# as "*light|lightclass|^conduct|" and on Ukrainian words whose English word
# comes from WordNet, and wordnet/reimport.sh hid the failure. Also checks
# that a strict compile still refuses those lines, so before-import is the
# only way past them. No WordNet database is needed.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
cd "$(dirname "$0")/.."
T=$(mktemp -d)
cp concepts.src lexicon.src lexicon_uk.src rules.src compile.rex "$T"/
mkdir "$T/wordnet"; : > "$T/wordnet/concepts_wn.src"; : > "$T/wordnet/lexicon_wn.src"
out=$(cd "$T" && rexx compile.rex . before-import 2>&1); rc=$?
lex=$(cat "$T/lexicon.words" 2>/dev/null | wc -l)
strict=$(cd "$T" && rexx compile.rex . 2>&1); src=$?
rm -rf "$T"
if [ $rc -ne 0 ]; then echo "FAIL compile before import:"; echo "$out" | tail -3; exit 1; fi
# a compiler that does not know before-import reads it as part of the folder
# name, finds nothing and writes nothing: that is not a pass
if [ "$lex" -lt 100 ]; then echo "FAIL compile before import wrote $lex lexicon lines"; echo "$out" | tail -3; exit 1; fi
if [ $src -eq 0 ]; then echo "FAIL a strict compile with no WordNet passed: before-import is not being tested"; exit 1; fi
echo "PASS compile before import ($(echo "$out" | grep -c 'left out') kind(s) of line waiting for WordNet)"
