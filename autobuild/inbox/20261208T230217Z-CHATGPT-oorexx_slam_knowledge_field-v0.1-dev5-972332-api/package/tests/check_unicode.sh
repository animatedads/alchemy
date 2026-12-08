#!/bin/bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
rexx tests/qualify_unicode.rex "$d"
# Append an illegal UTF-8 example after complete pages; no aggregate can escape.
cat tests/fixtures/quarantine.xml > "$d/bad.xml"
printf '\300\200' >> "$d/bad.xml"
rawsum=$(sha256sum < "$d/bad.xml"); rawsum=${rawsum%% *}
url=https://dumps.wikimedia.org/test
if sh audit_export.sh "$d/bad.xml" "$rawsum" 2026-11-01 "$url" 100 > "$d/out" 2>"$d/err"; then exit 1; fi
test ! -s "$d/out"
grep -Fq 'invalid UTF-8' "$d/err"
bzip2 -c "$d/bad.xml" > "$d/bad.bz2"
sum=$(sha256sum < "$d/bad.bz2"); sum=${sum%% *}
if bash audit_bzip2.sh "$d/bad.bz2" "$sum" 2026-11-01 "$url" "$(wc -c < "$d/bad.xml")" 100 > "$d/out" 2>"$d/err"; then exit 1; fi
test ! -s "$d/out"
grep -Fq 'invalid UTF-8' "$d/err"
echo 'raw and compressed Unicode rejection passed'
