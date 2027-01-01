#!/usr/bin/env bash
# Full-cadence V5V index, per-view tripwire monitoring, ooRexx causal prediction,
# and bounded original-source lookup. No semantic vessel identity is inferred.
set -euo pipefail
[ "$#" -eq 3 ] || { echo 'USAGE: run_dual_camera.sh NEW_CAMERA_SOURCE ORIGINAL_CAMERA_SOURCE OUTPUT_DIR' >&2; exit 2; }
new=$1 old=$2 out=$3
src=$(cd -- "$(dirname -- "$0")" && pwd)
[ -f "$new" ] && [ -f "$old" ] || { echo 'MISSING ORIGINAL STREAM' >&2; exit 3; }
mkdir -p "$out/bin"
out=$(cd "$out" && pwd)
new=$(realpath "$new");old=$(realpath "$old")
rexx=${REXX_BIN:-rexx}
command -v "$rexx" >/dev/null || [ -x "$rexx" ] || { echo 'ooRexx runtime unavailable; supply REXX_BIN' >&2; exit 3; }
gcc -O2 -Wall -Wextra -o "$out/bin/v5v_bulk_native_bitmap" "$src/v5v_bulk_native_bitmap.c" -lm
gcc -O2 -Wall -Wextra -o "$out/bin/v5v_line_scan_bitmap" "$src/v5v_line_scan_bitmap.c" -lm
export REXX_PATH="$src${REXX_PATH:+:$REXX_PATH}"
run_one() {
 local name=$1 input=$2 dir="$out/$1" frame_count sha dims
 mkdir -p "$dir/crops"
 cp "$src/$name.water_mask.psv" "$dir/water_mask.psv"
 cp "$src/$name.gates.psv" "$dir/gates.psv"
 dims=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate -of csv=p=0 "$input" | head -1)
 [ "$dims" = '1280,720,30/1' ] || { echo "UNQUALIFIED SOURCE FORMAT $name $dims" >&2; return 4; }
 sha=$(sha256sum "$input" | awk '{print $1}')
 printf 'SOURCE=%s\nSHA256=%s\n' "$name" "$sha" > "$dir/source.txt"
 ffprobe -v error -select_streams v:0 -show_entries frame=best_effort_timestamp_time -of default=noprint_wrappers=1:nokey=1 "$input" > "$dir/frames.pts"
 ffmpeg -nostdin -v error -i "$input" -map 0:v:0 -an -vf 'scale=80:45:flags=area' -fps_mode passthrough -pix_fmt rgb24 -f rawvideo -y "$dir/frames.rgb"
 frame_count=$(( $(stat -c %s "$dir/frames.rgb") / 10800 ))
 [ "$((frame_count*10800))" = "$(stat -c %s "$dir/frames.rgb")" ] || { echo 'INVALID RGB24 FRAME LENGTH' >&2; return 4; }
 [ "$(wc -l < "$dir/frames.pts")" = "$frame_count" ] || { echo 'TIMESTAMP FRAME COUNT MISMATCH' >&2; return 4; }
 "$out/bin/v5v_bulk_native_bitmap" "$dir/frames.rgb" "$dir/frames.pts" "$dir/water_mask.psv" "$dir/frames" "$sha" "$frame_count" | tee "$dir/codec.log"
 "$out/bin/v5v_line_scan_bitmap" "$dir/frames.nodes.psv" "$dir/frames.v5b" "$dir/water_mask.psv" "$dir/gates.psv" "$dir/lines.psv" "$dir/water.psv" | tee "$dir/scanner.log"
 "$rexx" "$src/follow_v5v_gate_movement.rex" "$dir/frames.nodes.psv" "$dir/water.psv" "$dir/gates.psv" "$dir/follow.psv" "$sha" | tee "$dir/follow.log"
 "$rexx" "$src/verify_tripwire_receipts.rex" "$dir/frames.nodes.psv" "$dir/follow.psv" "$dir/gates.psv" "$sha" | tee "$dir/verify.log"
 "$rexx" "$src/score_next_frame_boxes.rex" "$dir/follow.psv" "$dir/water.psv" "$dir/score.psv" "$sha" | tee "$dir/score.log"
 # MPEG-TS carrying an .mkv extension has unreliable random seeks. Remux, never recode.
 ffmpeg -nostdin -v error -i "$input" -map 0:v:0 -an -c copy -y "$dir/indexed.mkv"
}
run_one camera2 "$new"
run_one original "$old"
FERRY_ROOT="$out" FERRY_STREAM1="$new" FERRY_STREAM2="$old" python3 "$src/fulfil_source_lookups.py"
