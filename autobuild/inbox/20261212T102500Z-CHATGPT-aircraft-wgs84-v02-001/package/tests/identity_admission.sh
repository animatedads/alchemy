#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
# Each byte is tested at BOTH external input boundaries; the process must exit
# nonzero and MUST NOT print a single believable data/header line on stdout.
for hex in 00 01 02 03 04 05 06 07 08 09 0a 0b 0c 0d 0e 0f 10 11 12 13 14 15 16 17 18 19 1a 1b 1c 1d 1e 1f 7f 80 ff; do
  for kind in receivers flights; do
    rexx tests/make_bad_id.rex "$tmp/bad.tsv" "$kind" "$hex"
    if [ "$kind" = receivers ]; then
      set +e; rexx src/AdsbWgs84ToRelative.rex "$tmp/bad.tsv" fixtures/flight.synthetic.tsv 20 > "$tmp/out" 2>&1; rc=$?; set -e
    else
      set +e; rexx src/AdsbWgs84ToRelative.rex fixtures/receivers.synthetic.tsv "$tmp/bad.tsv" 20 > "$tmp/out" 2>&1; rc=$?; set -e
    fi
    [ "$rc" -ne 0 ] || { echo "FAIL: accepted $kind control $hex"; exit 1; }
    if grep -q '^cell_id' "$tmp/out"; then echo "FAIL: partial data for $kind $hex"; exit 1; fi
  done
done
# The name lookup deliberately refuses case-only collisions. The original
# spelling is never silently folded by a case-insensitive .Directory.
{
  printf 'cell_id\tlat_deg\tlon_deg\th_ellipsoid_m\n'
  printf 'A\t0\t0\t0\n'
  printf 'a\t0\t0.1\t0\n'
} > "$tmp/cells.tsv"
if rexx src/AdsbWgs84ToRelative.rex "$tmp/cells.tsv" fixtures/flight.synthetic.tsv 20 > "$tmp/out" 2>&1; then
  echo 'FAIL: case-colliding receiver identities accepted'; exit 1
fi
if grep -q '^cell_id' "$tmp/out"; then echo 'FAIL: partial output case-colliding cells'; exit 1; fi
{
 printf 'flight_id\temission_utc_s\tlat_deg\tlon_deg\th_ellipsoid_m\n'
 printf 'F\t1000\t0\t0.01\t1000\n'
 printf 'F\t1010\t0\t0.02\t1000\n'
 printf 'f\t1020\t0\t0.03\t1000\n'
 printf 'f\t1030\t0\t0.04\t1000\n'
} > "$tmp/flights.tsv"
if rexx src/AdsbWgs84ToRelative.rex fixtures/receivers.synthetic.tsv "$tmp/flights.tsv" 20 > "$tmp/out" 2>&1; then
  echo 'FAIL: case-colliding flight identities accepted'; exit 1
fi
if grep -q '^cell_id' "$tmp/out"; then echo 'FAIL: partial output case-colliding flights'; exit 1; fi
echo 'PASS 68 binary control-byte rejections and two case-collision rejections'
