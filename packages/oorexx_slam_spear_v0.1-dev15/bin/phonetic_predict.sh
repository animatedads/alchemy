#!/bin/sh
# Acoustic-only inference and independent lexical mapping.
# Usage: phonetic_predict.sh pcm packroot outputdir labels...
set -eu
[ "$#" -ge 4 ]
pcm=$1; packs=$2; out=$3; shift 3
mkdir "$out"
ms=$(($(stat -c%s "$pcm")/32))
pids=""
for label do
 (
  if [ "$label" = one ]; then matched=one; expanded=one; else matched="$label-matched"; expanded="$label-expanded"; fi
  pack="$packs/$matched"
  sha=$(awk -F '\t' '$1=="speaker-model.tsv"{print $2}' "$pack/freeze.tsv")
  rexx bin/decode_phones.rex "$pack/speaker-model.tsv" "$sha" "$pcm" "$out/$label.phones.tsv" 12000 > "$out/$label.phones.log"
  rexx bin/phones_to_words.rex "$pack" "$out/$label.phones.tsv" "$ms" "$out/$matched.words.tsv" > "$out/$matched.words.log"
  if [ "$matched" != "$expanded" ]; then
   cmp "$pack/speaker-model.tsv" "$packs/$expanded/speaker-model.tsv"
   rexx bin/phones_to_words.rex "$packs/$expanded" "$out/$label.phones.tsv" "$ms" "$out/$expanded.words.tsv" > "$out/$expanded.words.log"
  fi
 ) &
 pids="$pids $!"
done
s=0; for pid in $pids; do wait "$pid" || s=1; done
[ "$s" -eq 0 ]
(cd "$out"; sha256sum *.tsv > predictions.sha256)
