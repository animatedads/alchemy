#!/bin/sh
# Usage: freeze_matched.sh original_frozen new_acoustic_directory fresh_output
# Only the acoustic file changes; lexical files are byte-identical.
set -eu
[ "$#" -eq 3 ]
baseline=$1
learnt=$2
out=$3
[ -d "$baseline" ] && [ -d "$learnt" ] && [ -s "$learnt/speaker-model.tsv" ]
# Refuse to overwrite an existing checkpoint.
mkdir "$out"
names="speaker-model.tsv lexicon.tsv wordcounts.tsv generic.dict generic.jsgf generic-map.tsv"
[ "$(wc -l < "$baseline/freeze.tsv")" -eq 7 ]
[ "$(head -n 1 "$baseline/freeze.tsv")" = "$(printf 'component\tsha256')" ]
for name in $names; do
  expected=$(awk -F '\t' -v name="$name" '$1 == name {print $2}' "$baseline/freeze.tsv")
  actual=$(sha256sum < "$baseline/$name" | cut -d' ' -f1 | tr a-f A-F)
  [ "$expected" = "$actual" ]
done
cp "$learnt/speaker-model.tsv" "$out/speaker-model.tsv"
cp "$learnt/model-counts.tsv" "$out/model-counts.tsv"
for name in $names; do
  [ "$name" = speaker-model.tsv ] || cp "$baseline/$name" "$out/$name"
done
{
  printf 'component\tsha256\n'
  for name in $names; do
    printf '%s\t%s\n' "$name" "$(sha256sum < "$out/$name" | cut -d' ' -f1 | tr a-f A-F)"
  done
} > "$out/freeze.tsv"
