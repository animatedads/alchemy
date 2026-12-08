#!/bin/bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
raw=tests/fixtures/quarantine.xml
url=https://dumps.wikimedia.org/test
run() {
  local input=$1; shift
  local sum
  sum=$(sha256sum < "$input")
  sh audit_export.sh "$input" "${sum%% *}" 2026-11-01 "$url" "$@"
}
reject() {
  if run "$@" > "$d/out" 2>"$d/err"; then echo 'unexpected success' >&2; exit 1; fi
  test ! -s "$d/out"
}
reject "$raw"
grep -Fq 'text byte count mismatch' "$d/err"
reject "$raw" 1
grep -Fq 'quarantine budget exceeded' "$d/err"
reject "$raw" 1001
reject "$raw" 01
reject "$raw" -1
sed 's/sha1="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"/sha1="bad"/' "$raw" > "$d/bad.xml"
reject "$d/bad.xml" 2
sed 's/bytes="9"/bytes="0"/' "$raw" > "$d/zero.xml"
reject "$d/zero.xml" 2
sed 's@</mediawiki>@</wrong>@' "$raw" > "$d/broken.xml"
reject "$d/broken.xml" 2
out=$(run "$raw" 2)
grep -Fq 'pages=4 eligible=1 redirects=0 unavailable=3 other=0' <<< "$out"
grep -Fq 'missing_text=1 deleted=0 external=0' <<< "$out"
grep -Fq 'byte_mismatch=2 quarantine_budget=2' <<< "$out"
grep -Fq 'quarantined_page=43495437 revision=629845277 declared=9 decoded=7 sha1=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' <<< "$out"
grep -Fq 'quarantined_page=2 revision=12 declared=8 decoded=5' <<< "$out"
! grep -Eq 'Disputed|hello|é' <<< "$out"
bzip2 -c "$raw" > "$d/test.bz2"
digest=$(sha256sum < "$d/test.bz2"); digest=${digest%% *}
bound=$(wc -c < "$raw")
out=$(bash audit_bzip2.sh "$d/test.bz2" "$digest" 2026-11-01 "$url" "$bound" 2)
grep -Fq 'byte_mismatch=2 quarantine_budget=2' <<< "$out"
grep -Fq 'quarantined_page=43495437 revision=629845277 declared=9 decoded=7' <<< "$out"
for budget in 0 1; do
  if bash audit_bzip2.sh "$d/test.bz2" "$digest" 2026-11-01 "$url" "$bound" "$budget" > "$d/out" 2>"$d/err"; then exit 1; fi
  test ! -s "$d/out"
done
printf 'garbage' >> "$d/test.bz2"
digest=$(sha256sum < "$d/test.bz2"); digest=${digest%% *}
if bash audit_bzip2.sh "$d/test.bz2" "$digest" 2026-11-01 "$url" "$bound" 2 > "$d/out" 2>"$d/err"; then exit 1; fi
test ! -s "$d/out"
echo 'bounded quarantine, strict default, post-quarantine rejection and archive integrity passed'
