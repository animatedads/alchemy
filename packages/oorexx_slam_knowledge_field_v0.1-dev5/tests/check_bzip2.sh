#!/bin/bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
raw=tests/fixtures/current.xml
n=$(wc -c < "$raw")
bzip2 -c "$raw" > "$d/test.bz2"
digest() { sha256sum < "$1" | cut -d' ' -f1; }
audit() { bash audit_bzip2.sh "$1" "$(digest "$1")" 2026-11-01 https://dumps.wikimedia.org/test "$2"; }
expect_fail() {
  if audit "$1" "$2" > "$d/out" 2>"$d/err"; then echo 'invalid archive accepted' >&2; exit 1; fi
  [[ ! -s "$d/out" ]]
}
out=$(audit "$d/test.bz2" "$n")
grep -Fq 'pages=8 eligible=2 redirects=1 unavailable=2 other=3' <<< "$out"
grep -Fq "bytes=$n " <<< "$out"
grep -Fq 'digest_kind=BZIP2_SHA256' <<< "$out"
expect_fail "$d/test.bz2" "$((n-1))"
if bash audit_bzip2.sh "$d/test.bz2" "$(printf '%064d' 0)" 2026-11-01 https://dumps.wikimedia.org/test "$n"; then exit 1; fi
head -c -3 "$d/test.bz2" > "$d/trunc.bz2"
expect_fail "$d/trunc.bz2" "$n"
cp "$d/test.bz2" "$d/trail.bz2"
printf garbage >> "$d/trail.bz2"
expect_fail "$d/trail.bz2" "$n"
half=$((n/2))
head -c "$half" "$raw" | bzip2 -c > "$d/multi.bz2"
tail -c "+$((half+1))" "$raw" | bzip2 -c >> "$d/multi.bz2"
out=$(audit "$d/multi.bz2" "$n")
grep -Fq 'pages=8 eligible=2 redirects=1 unavailable=2 other=3' <<< "$out"
echo 'six compressed-input cases passed'
