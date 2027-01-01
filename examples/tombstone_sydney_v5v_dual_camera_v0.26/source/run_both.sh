#!/usr/bin/env bash
set -euo pipefail
root=/mnt/data/ferry_v026
run_one(){
 local n=$1 scene=$2; local out="$root/$scene" input="/mnt/data/stream${n}_20261101T011838Z.mkv"
 local hash; hash=$(sha256sum "$input" | awk '{print $1}')
 ffprobe -v error -select_streams v:0 -show_entries frame=best_effort_timestamp_time -of default=noprint_wrappers=1:nokey=1 "$input" > "$out/frames.pts"
 ffmpeg -nostdin -hide_banner -loglevel error -i "$input" -map 0:v:0 -an -vf 'scale=80:45:flags=area' -fps_mode passthrough -pix_fmt rgb24 -f rawvideo -y "$out/frames.rgb"
 local count;count=$(( $(stat -c %s "$out/frames.rgb") / 10800 ))
 [ "$(wc -l < "$out/frames.pts")" -eq "$count" ] || { echo "FAILED PTS count $scene"; exit 5; }
 [ "$count" -eq 1800 ] || { echo "BAD FRAME COUNT $scene $count"; exit 6; }
 "$root/src/v5v_bulk_native_bitmap" "$out/frames.rgb" "$out/frames.pts" "$out/water_mask.psv" "$out/frames" "$hash" "$count" > "$out/codec.log"
 "$root/src/v5v_line_scan_bitmap" "$out/frames.nodes.psv" "$out/frames.v5b" "$out/water_mask.psv" "$out/gates.psv" "$out/lines.psv" "$out/water.psv" > "$out/scanner.log"
 printf 'SOURCE=%s\nSHA256=%s\n' "$scene" "$hash" > "$out/source.txt"
 printf '%s PASS\n' "$scene"
}
run_one 1 camera2 & p1=$!
run_one 2 original & p2=$!
wait "$p1";wait "$p2"
cat "$root/camera2/codec.log" "$root/camera2/scanner.log" "$root/original/codec.log" "$root/original/scanner.log"
