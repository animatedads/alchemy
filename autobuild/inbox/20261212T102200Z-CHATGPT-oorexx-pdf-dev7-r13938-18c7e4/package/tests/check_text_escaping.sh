#!/bin/sh
set -eu
PDF="${1:?PDF path required}"
TEXT="${2:?text output path required}"
command -v pdftotext >/dev/null 2>&1 || { echo 'FAIL: pdftotext required for independent check' >&2; exit 2; }
pdftotext -layout "$PDF" "$TEXT"
for expected in \
  'Title escape probe: (alpha) \ omega' \
  'Subtitle escape probe: (beta) \ gamma' \
  'Footer escape probe: (delta) \ epsilon' \
  'Paragraph escape probe: (blue) \ spare' \
  'Field (label) \ A' \
  'Field escape probe: (5 m) \ rack' \
  'Section escape probe: (one) \ two' \
  'Link escape probe: (left) \ right' \
  'Table escape probe: (red) \ hook'
do
  if ! grep -Fq "$expected" "$TEXT"; then echo "FAIL: missing PDF literal roundtrip: $expected" >&2; exit 1; fi
done
printf '%s\n' 'PASS pdftotext roundtrip: 9 probes'
