#!/bin/sh
# Local development runner. The model digest is pinned before inference;
# score after output closes. The reference is captions, NOT a phonetic truth annotation.
# Usage: temporal_experiment.sh model pcm captions dict out label states eventPenalty
set -eu
[ "$#" -eq 8 ]
model=$1; pcm=$2; vtt=$3; dict=$4; out=$5; label=$6; states=$7; penalty=$8
sha=$(sha256sum < "$model" | cut -d' ' -f1 | tr a-f A-F)
ms=$(($(stat -c%s "$pcm")/32))
printf '%s\t%s\t%s\t%s\n' "$label" "$sha" "$states" "$penalty" > "$out/$label.policy.tsv"
rexx bin/decode_temporal.rex "$model" "$sha" "$pcm" "$out/$label.phones.tsv" "$out/$label.variants.tsv" "$states" "$penalty" 12000 > "$out/$label.log" 2>&1
(cd "$out"; sha256sum "$label.phones.tsv" "$label.variants.tsv" > "$label.predictions.sha256")
rexx bin/score_phones.rex "$dict" "$vtt" "$out/$label.phones.tsv" "$ms" > "$out/$label.score"
cat "$out/$label.log" "$out/$label.score"
