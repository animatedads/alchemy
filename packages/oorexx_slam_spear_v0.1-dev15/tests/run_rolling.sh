#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p work/rolling
rexx tests/rolling_long_test.rex "$PWD/work/rolling"
p="$PWD/work/rolling"
sha=$(sha256sum < "$p/synthetic-model.tsv" | cut -d' ' -f1 | tr a-f A-F)
rexx bin/decode_rolling.rex "$p/synthetic-model.tsv" "$sha" "$p/synthetic.s16le" "$p/phones.tsv" "$p/variants.tsv" "$p/seams.tsv" 3 1.5
ms=$(($(stat -c%s "$p/synthetic.s16le")/32))
awk -F '\t' -v ms="$ms" 'NR>1{if($3!=last||$4<=$3)exit 2; last=$4} END{if(last!=ms)exit 3}' "$p/phones.tsv"
[ "$(wc -l < "$p/seams.tsv")" -eq 2 ]
echo 'PASS two full rolling contexts, one join, exact timeline coverage'
