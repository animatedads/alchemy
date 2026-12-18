#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?Accepted Alchemy checkout required}"
adapter="$ALCHEMY_REPO_ROOT/packages/oorexx_aircraft_wgs84_adapter_v0.2"
[ -f "$adapter/src/AdsbWgs84ToRelative.rex" ] || { echo 'BLOCKED: accepted WGS84 adapter missing'; exit 2; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
sh admit.sh fixtures/manifest.synthetic.tsv fixtures/dataset.synthetic.tsv > "$tmp/flight.tsv"
(cd "$adapter" && rexx src/AdsbWgs84ToRelative.rex fixtures/receivers.synthetic.tsv "$tmp/flight.tsv" 20) > "$tmp/relative.tsv"
[ "$(wc -l < "$tmp/relative.tsv")" -eq 9 ] || { echo 'FAIL adapter row count'; exit 1; }
echo 'PASS admitted dataset to accepted WGS84 adapter'
