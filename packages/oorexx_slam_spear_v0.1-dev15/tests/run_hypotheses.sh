#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p work/hypotheses
p="$PWD/work/hypotheses"
rexx tests/hypothesis_test.rex
rexx tests/rolling_long_test.rex "$p"
sha=$(sha256sum < "$p/synthetic-model.tsv" | cut -d' ' -f1 | tr a-f A-F)
rexx bin/decode_rolling.rex "$p/synthetic-model.tsv" "$sha" "$p/synthetic.s16le" "$p/phones.tsv" "$p/variants.tsv" "$p/seams.tsv" 3 1.5
rexx bin/decode_rolling.rex "$p/synthetic-model.tsv" "$sha" "$p/synthetic.s16le" "$p/hphones.tsv" "$p/hvariants.tsv" "$p/hseams.tsv" 3 1.5 "$p/hypotheses.tsv" 2
cmp "$p/phones.tsv" "$p/hphones.tsv"
cmp "$p/variants.tsv" "$p/hvariants.tsv"
cmp "$p/seams.tsv" "$p/hseams.tsv"
echo 'PASS exact path, variants, seams when exporting hypotheses'
ms=$(($(stat -c%s "$p/synthetic.s16le")/32))
# Every event owns one unique contiguous interval with exactly one chosen row;
# ordered deltas and unique canonical alternatives are mandatory.
awk -F '\t' -v ms="$ms" '
 NR==1{if(NF!=14)exit 1;next}
 {
   if(NF!=14 || $2<=$1 || $14!=1 || $3!=$1)exit 2
   if($1!=start || $2!=end){
      if(NR>2 && picked!=1)exit 3
      if($1!=end)exit 4
      start=$1; end=$2; picked=0; rank=0; delta=0; delete seen
      if($11!=0)exit 5
   }
   if(seen[$4]++ || $12<=rank || $11<delta)exit 6
   rank=$12; delta=$11; picked+=$13
 }
 END {if(end!=ms || picked!=1)exit 7}
' "$p/hypotheses.tsv"
echo 'PASS unique candidates, ordered acoustic deltas and full timeline'
# Deliberately insufficient audio: no score, no fusion eligibility.
dd if="$p/synthetic.s16le" of="$p/short.s16le" bs=32 count=15 2>/dev/null
rexx bin/decode_rolling.rex "$p/synthetic-model.tsv" "$sha" "$p/short.s16le" "$p/short-phones.tsv" "$p/short-variants.tsv" "$p/short-seams.tsv" 3 1.5 "$p/short-hypotheses.tsv" 2
awk -F '\t' 'NR==2{if($1!=0 || $2!=15 || $5!="NO-FRAME" || $6!="NA" || $13!=1 || $14!=0)exit 1} END{if(NR!=2)exit 2}' "$p/short-hypotheses.tsv"
echo 'PASS no-frame fallback does not permit predictor fusion'
