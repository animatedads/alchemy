#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")" && pwd)
shot=${1:?USAGE: qualify_cam2.sh /path/to/user-screenshot.jpg}
sha=cb614305b3f9f9417e2968cead937e8e759515fe99fbe3de7eaa6360933f752c
[ "$(sha256sum "$shot" | cut -d' ' -f1)" = "$sha" ] || { echo 'FAIL SOURCE SCREENSHOT SHA256 MISMATCH' >&2; exit 8; }
IFS=, read -r width height < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$shot")
[ "$width:$height" = '1536:709' ] || { echo 'FAIL screenshot viewport calibration' >&2; exit 8; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ffmpeg -hide_banner -loglevel error -i "$shot" -vf 'crop=1260:709:138:0,scale=80:45:flags=area' -frames:v 1 -pix_fmt rgb24 -f rawvideo "$tmp/frame.rgb"
[ "$(wc -c < "$tmp/frame.rgb")" = '10800' ] || exit 8
printf '0.0\n' > "$tmp/pts"
"$root/v5v_bulk_native_bitmap" "$tmp/frame.rgb" "$tmp/pts" "$root/cam2.water_bitmap.psv" "$tmp/frame" "$sha" 1
"$root/v5v_line_scan_bitmap" "$tmp/frame.nodes.psv" "$tmp/frame.v5b" "$root/cam2.water_bitmap.psv" "$root/cam2.gates.psv" "$tmp/lines" "$tmp/water"
[ "$(wc -c < "$tmp/frame.v5b")" = '2250' ] || exit 8
[ "$(wc -l < "$tmp/lines")" = '1' ] || exit 8
check_negative(){
 local label="$1" mask="$2" gates="$3" nodes="$4" v5b="$5"
 if "$root/v5v_line_scan_bitmap" "$nodes" "$v5b" "$mask" "$gates" "$tmp/out.line" "$tmp/out.water" > "$tmp/err" 2>&1;then
  echo "FAIL negative '$label' was admitted" >&2;exit 9
 fi
 grep -q 'V5V_LINE_SCAN_FAIL' "$tmp/err" || { echo "FAIL '$label' did not fail through fail-closed path" >&2; cat "$tmp/err"; exit 9; }
 echo "NEGATIVE PASS: $label"
}
cp "$root/cam2.water_bitmap.psv" "$tmp/mask"
# 1. Corrupt the very first water bitmap cell.
sed -i '2s/^0|/0|Z/' "$tmp/mask"
check_negative nonbinary_mask "$tmp/mask" "$root/cam2.gates.psv" "$tmp/frame.nodes.psv" "$tmp/frame.v5b"
# 2. Row order violation.
cp "$root/cam2.water_bitmap.psv" "$tmp/mask"
sed -i '3s/^1|/9|/' "$tmp/mask"
check_negative mask_row_order "$tmp/mask" "$root/cam2.gates.psv" "$tmp/frame.nodes.psv" "$tmp/frame.v5b"
# 3. Authority tamper.
cp "$root/cam2.water_bitmap.psv" "$tmp/mask"
sed -i '2s/PROVISIONAL_WATER_MOVEMENT_ONLY/TESTED/' "$tmp/mask"
check_negative mask_authority "$tmp/mask" "$root/cam2.gates.psv" "$tmp/frame.nodes.psv" "$tmp/frame.v5b"
# 4. Missing last row.
cp "$root/cam2.water_bitmap.psv" "$tmp/mask"
sed -i '$d' "$tmp/mask"
check_negative truncated_mask "$tmp/mask" "$root/cam2.gates.psv" "$tmp/frame.nodes.psv" "$tmp/frame.v5b"
# 5. Gate placed outside water mask.
cp "$root/cam2.gates.psv" "$tmp/gates"
sed -i '2c\WEST_CHANNEL|15|1|15|4|1.7|PROVISIONAL_NOT_USER_TRACED' "$tmp/gates"
check_negative gate_outside_water "$root/cam2.water_bitmap.psv" "$tmp/gates" "$tmp/frame.nodes.psv" "$tmp/frame.v5b"
# 6. Fabricate tested observation.
cp "$tmp/frame.nodes.psv" "$tmp/nodes"
sed -i '2s/OBSERVED_UNTESTED/TESTED/' "$tmp/nodes"
check_negative forged_tested "$root/cam2.water_bitmap.psv" "$root/cam2.gates.psv" "$tmp/nodes" "$tmp/frame.v5b"
# 7. Truncate source packed keyframe.
head -c 2200 "$tmp/frame.v5b" > "$tmp/short.v5b"
check_negative truncated_v5v "$root/cam2.water_bitmap.psv" "$root/cam2.gates.psv" "$tmp/frame.nodes.psv" "$tmp/short.v5b"
# 8. Replace the source identity with blank hash.
cp "$tmp/frame.nodes.psv" "$tmp/nodes"
sed -i '2s/sha256:[0123456789abcdef]*/sha256:nope/' "$tmp/nodes"
check_negative forged_source "$root/cam2.water_bitmap.psv" "$root/cam2.gates.psv" "$tmp/nodes" "$tmp/frame.v5b"
echo 'CAMERA 2 REGISTRATION QUALIFICATION PASS: 1/1 keyframe, 3 gates; negative 8/8'
