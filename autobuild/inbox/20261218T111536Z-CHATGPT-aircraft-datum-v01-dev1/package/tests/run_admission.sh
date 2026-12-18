#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
sh admit.sh fixtures/manifest.synthetic.tsv fixtures/dataset.synthetic.tsv > "$tmp/out"
[ "$(wc -l < "$tmp/out")" -eq 5 ]
grep -q 'h_ellipsoid_m' "$tmp/out"
for mutation in height time digest identity; do
  case "$mutation" in
    height) sed 's/WGS84_ELLIPSOID_M/BAROMETRIC_M/' fixtures/manifest.synthetic.tsv > "$tmp/manifest" ;;
    time) sed 's/UTC_UNIX_S/LOCAL_TIME/' fixtures/manifest.synthetic.tsv > "$tmp/manifest" ;;
    digest) sed 's/SYNTHETIC-TEST/SYNTHETIC-TEST/; 2s/[a-f0-9]\{64\}/0000000000000000000000000000000000000000000000000000000000000000/' fixtures/manifest.synthetic.tsv > "$tmp/manifest" ;;
    identity) sed 's/SYNTHETIC-TEST/bad\/path/' fixtures/manifest.synthetic.tsv > "$tmp/manifest" ;;
  esac
  if sh admit.sh "$tmp/manifest" fixtures/dataset.synthetic.tsv > "$tmp/rejected" 2> "$tmp/error"; then
    echo "FAIL accepted $mutation"; exit 1
  fi
  [ ! -s "$tmp/rejected" ] || { echo "FAIL partial output $mutation"; exit 1; }
done
for mutation in utc latitude token short; do
  case "$mutation" in
    utc) sed 's/1700000010/1700000000/' fixtures/dataset.synthetic.tsv > "$tmp/data" ;;
    latitude) sed 's/51.51/91/' fixtures/dataset.synthetic.tsv > "$tmp/data" ;;
    token) sed 's/SYNTH1/bad\/id/g' fixtures/dataset.synthetic.tsv > "$tmp/data" ;;
    short) head -n 2 fixtures/dataset.synthetic.tsv > "$tmp/data" ;;
  esac
  digest=$(sha256sum "$tmp/data" | cut -d ' ' -f 1)
  { head -n 1 fixtures/manifest.synthetic.tsv; printf 'SYNTHETIC\tWGS84_ELLIPSOID_M\tUTC_UNIX_S\t%s\tSYNTHETIC-TEST\n' "$digest"; } > "$tmp/manifest"
  if sh admit.sh "$tmp/manifest" "$tmp/data" > "$tmp/rejected" 2> "$tmp/error"; then
    echo "FAIL accepted $mutation"; exit 1
  fi
  [ ! -s "$tmp/rejected" ] || { echo "FAIL partial output $mutation"; exit 1; }
done
echo 'PASS dataset admission and eight rejection cases' 
rexx tests/job_test.rex
