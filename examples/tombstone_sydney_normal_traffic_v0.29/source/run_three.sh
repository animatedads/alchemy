#!/bin/sh
# Strict reproduction from original user-provided 3 MPEG-TS (incorrectly .mkv named).
# Source video/audio never edited; ignore sound. Visual intelligence: V5V native C plus ooRexx Camera follow.
set -eu
[ "$#" = 4 ] || { echo "Usage: run_three.sh stream1.mkv stream2.mkv stream3.mkv out_dir" >&2; exit 2; }
HERE=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
ROOT=$4; mkdir -p "$ROOT"; ROOT=$(CDPATH='' cd -- "$ROOT" && pwd)
: "${REXX_BIN:=rexx}"
command -v "$REXX_BIN" >/dev/null || { echo 'ooRexx unavailable; export REXX_BIN and LD_LIBRARY_PATH' >&2; exit 3; }
export REXX_PATH="$HERE${REXX_PATH:+:$REXX_PATH}"
gcc -O2 -Wall -Wextra -o "$ROOT/v5v_bulk_native_bitmap" "$HERE/v5v_bulk_native_bitmap.c" -lm
gcc -O2 -Wall -Wextra -o "$ROOT/v5v_line_scan_bitmap" "$HERE/v5v_line_scan_bitmap.c" -lm
: > "$ROOT/actual_source_sha256.txt"
for k in 1 2 3; do
  case "$k" in 1) input=$1; dim=1280,720,30/1;; 2) input=$2; dim=1280,720,30/1;; 3) input=$3; dim=640,360,30/1;; esac
  [ -f "$input" ] || { echo "Missing source $k" >&2; exit 4; }
  actual=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate -of csv=p=0 "$input" | head -1)
  [ "$actual" = "$dim" ] || { echo "Unexpected stream $k format: $actual" >&2; exit 5; }
  sha=$(sha256sum "$input" | awk '{print $1}')
  cp "$HERE/cam${k}.water_mask.psv" "$ROOT/cam${k}.water_mask.psv"
  cp "$HERE/cam${k}.gates.psv" "$ROOT/cam${k}.gates.psv"
  ffprobe -v error -select_streams v:0 -show_entries frame=best_effort_timestamp_time -of default=noprint_wrappers=1:nokey=1 "$input" > "$ROOT/s${k}.pts"
  ffmpeg -nostdin -v error -i "$input" -map 0:v:0 -an -vf 'scale=80:45:flags=area' -fps_mode passthrough -pix_fmt rgb24 -f rawvideo -y "$ROOT/s${k}.rgb"
  count=$(wc -l < "$ROOT/s${k}.pts")
  [ "$count" = 1800 ] || { echo "Incorrect $k frame count $count" >&2; exit 5; }
  [ "$(stat -c %s "$ROOT/s${k}.rgb")" = "$((count*10800))" ] || { echo "RGB24/PTS mismatch" >&2; exit 5; }
  "$ROOT/v5v_bulk_native_bitmap" "$ROOT/s${k}.rgb" "$ROOT/s${k}.pts" "$ROOT/cam${k}.water_mask.psv" "$ROOT/s${k}" "$sha" "$count" | tee "$ROOT/s${k}.codec.log"
  "$ROOT/v5v_line_scan_bitmap" "$ROOT/s${k}.nodes.psv" "$ROOT/s${k}.v5b" "$ROOT/cam${k}.water_mask.psv" "$ROOT/cam${k}.gates.psv" "$ROOT/s${k}.lines.psv" "$ROOT/s${k}.water.psv" | tee "$ROOT/s${k}.scanner.log"
  "$REXX_BIN" "$HERE/follow_v5v_gate_movement.rex" "$ROOT/s${k}.nodes.psv" "$ROOT/s${k}.water.psv" "$ROOT/cam${k}.gates.psv" "$ROOT/s${k}.follow.psv" "$sha" | tee "$ROOT/s${k}.follow.log"
  "$REXX_BIN" "$HERE/verify_tripwire_receipts.rex" "$ROOT/s${k}.nodes.psv" "$ROOT/s${k}.follow.psv" "$ROOT/cam${k}.gates.psv" "$sha" | tee "$ROOT/s${k}.verify.log"
  printf '%s  stream%s\n' "$sha" "$k" >> "$ROOT/actual_source_sha256.txt"
done
"$REXX_BIN" "$HERE/test_v5v_tripwire_follow.rex"
