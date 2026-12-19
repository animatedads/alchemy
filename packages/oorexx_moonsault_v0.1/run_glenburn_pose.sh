#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
export REXX_PATH="$ROOT/src${REXX_PATH:+:$REXX_PATH}"
REXX=${REXX:-rexx}
"$REXX" "$ROOT/tests/test_single_body_pose.rex"
"$REXX" "$ROOT/tests/test_moon_disk_centroid.rex"
if [ -n "${GLENBURN_JPEG:-}" ]; then
  if [ -z "${MOA_SRC:-}" ]; then
    echo 'FAIL: MOA_SRC must point to shared Media Object Access src for private JPEG test' >&2
    exit 2
  fi
  export REXX_PATH="$MOA_SRC:$REXX_PATH"
  "$REXX" "$ROOT/tests/test_glenburn_real_jpeg.rex" "$GLENBURN_JPEG"
fi