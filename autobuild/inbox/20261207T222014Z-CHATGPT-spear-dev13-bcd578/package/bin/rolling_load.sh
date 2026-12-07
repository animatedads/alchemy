#!/bin/sh
# Learn ONLY from a completed test. Previous plan is immutable; new packs
# are written to fresh output directories. Usage: recordingNumber
# testdir previousPlan modelRoot baselinePack freshOut packRoot label
set -eu
[ "$#" -eq 8 ]
n=$1; testdir=$2; prev=$3; root=$4; baseline=$5; out=$6; packs=$7; label=$8
(cd "$testdir"; sha256sum -c predictions-before-reference.sha256)
# Each prediction must have a successfully completed WER score.
for f in "$testdir"/*.tsv; do [ -s "${f%.tsv}.score" ]; done
[ -s "$testdir/captions.vtt" ]; [ -s "$testdir/audio.s16le" ]
mkdir "$out"; mkdir "$out/aligned" "$out/trained"
rexx bin/align_recording.rex "$root" "$testdir/audio.s16le" "$testdir/captions.vtt" "$out/aligned" "$n" > "$out/align.log" 2>&1
cat "$out/align.log" | tail -3
cp "$prev" "$out/trained/plan.tsv"
manifest="$out/aligned/train.tsv"; captions="$testdir/captions.vtt"
printf '%s\t%s\t%s\t%s\n' "$manifest" "$(sha256sum < "$manifest" | cut -d' ' -f1 | tr a-f A-F)" "$captions" "$(sha256sum < "$captions" | cut -d' ' -f1 | tr a-f A-F)" >> "$out/trained/plan.tsv"
rexx bin/train_cumulative.rex "$root" "$out/trained" "$out/trained/plan.tsv" > "$out/learn.log" 2>&1
cat "$out/learn.log"
# Local staged caption paths are space-free per dev4 contract.
vtts=$(awk -F '\t' 'NR>1{print $3}' "$out/trained/plan.tsv")
# shellcheck disable=SC2086
rexx bin/freeze_multiple.rex "$out/trained" $vtts
bin/freeze_matched.sh "$baseline" "$out/trained" "$packs/$label-matched"
mkdir "$packs/$label-expanded"
for f in speaker-model.tsv lexicon.tsv wordcounts.tsv generic.dict generic.jsgf generic-map.tsv freeze.tsv model-counts.tsv; do cp "$out/trained/$f" "$packs/$label-expanded/$f"; done
cmp "$packs/$label-expanded/speaker-model.tsv" "$packs/$label-matched/speaker-model.tsv"
for f in lexicon.tsv wordcounts.tsv generic.dict generic.jsgf generic-map.tsv; do cmp "$baseline/$f" "$packs/$label-matched/$f"; done
