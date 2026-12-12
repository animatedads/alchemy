#!/bin/sh
set -eu
cd "$(dirname "$0")"
command -v rexx >/dev/null || { echo 'FAIL: genuine ooRexx required'; exit 1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
rexx src/AdsbWgs84ToRelative.rex fixtures/receivers.synthetic.tsv fixtures/flight.synthetic.tsv 20 > "$tmp/relative.tsv"
rexx tests/geometry_test.rex "$tmp/relative.tsv"
for bad in flight_duplicate.synthetic.tsv flight_gap.synthetic.tsv flight_bad_lat.synthetic.tsv flight_noncontiguous.synthetic.tsv flight_bad_height.synthetic.tsv flight_bad_utc.synthetic.tsv; do
  if rexx src/AdsbWgs84ToRelative.rex fixtures/receivers.synthetic.tsv "fixtures/$bad" 20 > "$tmp/bad.tsv" 2>&1; then echo "FAIL: admitted $bad"; exit 1; fi
done
printf '%s\n' 'PASS six fail-closed malformed flight fixtures'
if [ -n "${OOREXX_ACOUSTIC_PACKAGE_ROOT:-}" ]; then
  root=$OOREXX_ACOUSTIC_PACKAGE_ROOT
else
  : "${ALCHEMY_REPO_ROOT:?Need Alchemy repo for integration test}"
  root="$ALCHEMY_REPO_ROOT/packages/oorexx_aircraft_acoustic_geolocation_v0.1-dev4"
fi
[ -f "$root/src/DopplerTrackPredictor.rex" ] || { echo 'FAIL: required Doppler predictor missing'; exit 1; }
(cd "$root" && rexx src/DopplerTrackPredictor.rex "$tmp/relative.tsv") > "$tmp/doppler.tsv"
rexx tests/doppler_interop_test.rex "$tmp/doppler.tsv"
echo 'PASS WGS84 adapter and published Doppler contract'
rexx tests/identity_test.rex
sh tests/identity_admission.sh
REXX_PATH="$(pwd)/src:$(pwd)/examples${REXX_PATH:+:$REXX_PATH}"; export REXX_PATH
rexx tests/emulator/job_unit.rex
rexx tests/emulator/dynamic_package.rex
