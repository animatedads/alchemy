#!/bin/sh
# Required, native-free MP4 metadata contract for Alchemy Autobuild.
# A failure is fatal; optional PNG/JPEG/H264 field tests are not substituted.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$root/tests"
runner=${REXX:-rexx}
if ! command -v "$runner" >/dev/null 2>&1; then
  echo "FAIL: ooRexx executable missing: $runner" >&2
  exit 127
fi
count=0
for test in \
  test_mp4_cold_import.rex \
  test_sparse_mp4.rex \
  test_seek_index.rex \
  test_mp4_sample_table.rex \
  test_mp4_co64.rex \
  test_mp4_elst.rex \
  test_mp4_track_elst.rex \
  test_media_cache_1gb.rex \
  test_mp4_index_snapshot.rex \
  test_mp4_avcc_config.rex \
  test_mp4_stz2_implicit_sync.rex
do
  printf '%s\n' "AUTOBUILD RUN $test"
  "$runner" "$test"
  count=$((count + 1))
done
printf '%s\n' "PASS: $count native ooRexx MP4 metadata, sparse ranges, source identity and index tests"
