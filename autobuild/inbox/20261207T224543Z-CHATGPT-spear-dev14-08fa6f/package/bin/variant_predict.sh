#!/bin/sh
# Variant candidates plus parent projection. Word reconstructor receives the
# parent stream only; no raw audio or variant statistics.
set -eu
[ "$#" -eq 5 ]
pcm=$1; packs=$2; variants=$3; out=$4; label=$5
ms=$(($(stat -c%s "$pcm")/32))
if [ "$label" = one ]; then matched=one; expanded=one; else matched="$label-matched"; expanded="$label-expanded"; fi
vs="$variants/$label"
[ -s "$vs/variant-model.tsv" ]; [ -s "$vs/variants.tsv" ]
sha=$(sha256sum < "$vs/variant-model.tsv" | cut -d' ' -f1 | tr a-f A-F)
msha=$(sha256sum < "$vs/variants.tsv" | cut -d' ' -f1 | tr a-f A-F)
# Bind actual selected model and parent map to this inference, before use.
printf 'component\tsha256\nvariant-model.tsv\t%s\nvariants.tsv\t%s\n' "$sha" "$msha" > "$out/$label.freeze.tsv"
rexx bin/decode_phones.rex "$vs/variant-model.tsv" "$sha" "$pcm" "$out/$label.phones.tsv" 12000 "$vs/variants.tsv" "$msha" "$out/$label.variants.tsv" > "$out/$label.phones.log"
rexx bin/phones_to_words.rex "$packs/$matched" "$out/$label.phones.tsv" "$ms" "$out/$matched.words.tsv" > "$out/$matched.words.log"
if [ "$matched" != "$expanded" ]; then
 rexx bin/phones_to_words.rex "$packs/$expanded" "$out/$label.phones.tsv" "$ms" "$out/$expanded.words.tsv" > "$out/$expanded.words.log"
fi
