#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$HERE"
sha256sum -c MANIFEST.sha256
if [[ $# -gt 1 ]]; then
  echo "Usage: $0 [oorexx-5.3.0-13938.ubuntu2404.x86_64.deb]" >&2
  exit 2
fi
if [[ $# -eq 1 ]]; then
  DEB="$(realpath "$1")"
  [[ "$(dpkg-deb -f "$DEB" Package)" == oorexx ]]
  dpkg-deb -x "$DEB" "$WORK/runtime"
  export PATH="$WORK/runtime/usr/local/bin:$PATH"
  export LD_LIBRARY_PATH="$WORK/runtime/usr/local/lib:$WORK/runtime/usr/local/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
command -v rexx
rexx -v
export REXX_PATH="$HERE/src${REXX_PATH:+:$REXX_PATH}"
for test in test_unix_slam450 test_utc_rejection test_single_body_pose test_moon_disk_centroid test_glenburn_daylight_moon_20261121 test_ephemeris; do
  echo "RUN $test"
  rexx "$HERE/tests/$test.rex"
done
echo "PASS Moonsault UTC and conditional attitude source qualification"
