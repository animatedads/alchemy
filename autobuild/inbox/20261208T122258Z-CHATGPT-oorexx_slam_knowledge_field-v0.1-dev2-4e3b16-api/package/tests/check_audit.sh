#!/bin/sh
set -eu
fixture=tests/fixtures/current.xml
hash=$(sha256sum < "$fixture")
hash=${hash%% *}
out=$(sh audit_export.sh "$fixture" "$hash" 2026-11-01 https://dumps.wikimedia.org/test)
echo "$out"
printf '%s\n' "$out" | grep -Fx 'pages=8 eligible=2 redirects=1 unavailable=2 other=3'
if sh audit_export.sh "$fixture" "$(printf '%064d' 0)" 2026-11-01 https://dumps.wikimedia.org/test; then
  echo 'FAIL bad digest' >&2; exit 1
else
  rc=$?
  [ "$rc" -eq 3 ] || exit 1
fi
echo 'checksum gate and aggregate output passed'
