#!/bin/sh
# FIELD gate, intentionally separate from the native-free Autobuilder core.
# Builds H264 codec + raster providers ONLY. Do not require PNG/JPEG headers
# or load those classes while qualifying MP4 video seek and RGB pixels.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
: "${MEDIA_MP4_REAL_1:?set MEDIA_MP4_REAL_1 to a resident, readable MP4 original}"
: "${MEDIA_MP4_REAL_2:?set MEDIA_MP4_REAL_2 to a second resident, readable MP4 original}"
: "${OOREXX_ROOT:=/usr/local}"
runner=${REXX:-rexx}
command -v "$runner" >/dev/null 2>&1 || {
  echo "FAIL: missing native ooRexx runtime: $runner" >&2
  exit 127
}
case "$MEDIA_MP4_REAL_1" in /*) ;; *) MEDIA_MP4_REAL_1="$PWD/$MEDIA_MP4_REAL_1" ;; esac
case "$MEDIA_MP4_REAL_2" in /*) ;; *) MEDIA_MP4_REAL_2="$PWD/$MEDIA_MP4_REAL_2" ;; esac
for original in "$MEDIA_MP4_REAL_1" "$MEDIA_MP4_REAL_2"; do
  test -r "$original" || {
    echo "FAIL: resident source cannot be read: $original" >&2
    exit 2
  }
done
if test "$MEDIA_MP4_REAL_1" -ef "$MEDIA_MP4_REAL_2"; then
  echo "FAIL: two distinct resident originals are required" >&2
  exit 2
fi
make -C "$root/native" -f Makefile OOREXX_ROOT="$OOREXX_ROOT" libmoa_h264.so
make -C "$root/native" -f Makefile.png OOREXX_ROOT="$OOREXX_ROOT" libmoa_raster.so
make -C "$root/native" -f Makefile.raster_ops OOREXX_ROOT="$OOREXX_ROOT" libmoa_raster_ops.so
LD_LIBRARY_PATH="$root/native:$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
REXX_PATH="$root/src:$root/tests/support${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH REXX_PATH
cd "$root/tests"
for original in "$MEDIA_MP4_REAL_1" "$MEDIA_MP4_REAL_2"; do
  printf '%s\n' "FIELD MP4 canonical-vs-independent decoder equivalence"
  "$runner" test_mp4_production_h264.rex "$original"
done
echo "FIELD_PASS: two MP4 originals, three native H264 hot seeks each, RGB24 equality"
