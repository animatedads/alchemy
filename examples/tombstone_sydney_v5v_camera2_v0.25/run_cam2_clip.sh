#!/usr/bin/env bash
# Decode ORIGINAL source cadence into V5V; never discard frames or overwrite the source.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")" && pwd)
[ "$#" -eq 2 ] || { echo 'USAGE: run_cam2_clip.sh ORIGINAL_CAMERA_VIDEO.mp4 OUTPUT_DIRECTORY' >&2; exit 2; }
clip=$1; out=$2
[ -f "$clip" ] || { echo 'NO VIDEO SOURCE: cannot process YouTube URL directly; supply captured source file' >&2; exit 2; }
[ "${CAMERA_VIEW_STABLE:-0}" = '1' ] || { echo 'VIEW CALIBRATION REQUIRED: set CAMERA_VIEW_STABLE=1 only after confirming no pan/zoom from registered still' >&2; exit 3; }
mkdir -p "$out"
[ "$(realpath "$out")" != "$(realpath "$(dirname "$clip")")" ] || { echo 'OUTPUT MUST BE SEPARATE FROM ORIGINAL SOURCE DIRECTORY' >&2; exit 3; }
read -r width height < <(IFS=, read -r w h < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$clip"); printf '%s %s\n' "$w" "$h")
[ $((width*9)) -eq $((height*16)) ] || { echo 'SOURCE VIEWPORT MUST BE 16:9; re-register if it includes side panels' >&2; exit 4; }
sha=$(sha256sum "$clip" | awk '{print $1}')
ffmpeg -hide_banner -loglevel error -i "$clip" -map 0:v:0 -an -vf 'scale=80:45:flags=area' -fps_mode passthrough -pix_fmt rgb24 -f rawvideo "$out/frames.rgb"
ffprobe -v error -select_streams v:0 -show_entries frame=best_effort_timestamp_time -of default=noprint_wrappers=1:nokey=1 "$clip" > "$out/frames.pts"
bytes=$(wc -c < "$out/frames.rgb")
[ $((bytes%10800)) -eq 0 ] || { echo 'INVALID FRAME BYTES' >&2; exit 5; }
frames=$((bytes/10800))
[ "$frames" -gt 1 ] || { echo 'VIDEO MUST HAVE MULTIPLE FRAMES' >&2; exit 5; }
[ "$(wc -l < "$out/frames.pts")" -eq "$frames" ] || { echo 'PTS/FRAME COUNT MISMATCH' >&2; exit 5; }
"$root/v5v_bulk_native_bitmap" "$out/frames.rgb" "$out/frames.pts" "$root/cam2.water_bitmap.psv" "$out/frames" "$sha" "$frames"
"$root/v5v_line_scan_bitmap" "$out/frames.nodes.psv" "$out/frames.v5b" "$root/cam2.water_bitmap.psv" "$root/cam2.gates.psv" "$out/lines.psv" "$out/water.psv"
printf '%s\n' "CAMERA2 SOURCE REF sha256:$sha" "V5V FRAMES=$frames" 'CAMERA2 SEMANTIC EVIDENCE=OBSERVED_UNTESTED' 'SECOND PASS NOT RUN: provide image classifier and temporal training set separately'
