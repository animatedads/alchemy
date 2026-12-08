#!/bin/bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
raw=tests/fixtures/missing.xml
digest=$(sha256sum < "$raw"); digest=${digest%% *}
out=$(sh audit_export.sh "$raw" "$digest" 2026-11-01 https://dumps.wikimedia.org/test)
grep -Fq 'pages=6 eligible=1 redirects=0 unavailable=4 other=1' <<< "$out"
grep -Fq 'missing_text=2 deleted=1 external=1' <<< "$out"
bzip2 -c "$raw" > "$d/test.bz2"
digest=$(sha256sum < "$d/test.bz2"); digest=${digest%% *}
out=$(bash audit_bzip2.sh "$d/test.bz2" "$digest" 2026-11-01 https://dumps.wikimedia.org/test "$(wc -c < "$raw")")
grep -Fq 'pages=6 eligible=1 redirects=0 unavailable=4 other=1' <<< "$out"
grep -Fq 'missing_text=2 deleted=1 external=1' <<< "$out"
echo 'raw and compressed missing-revision accounting passed'
