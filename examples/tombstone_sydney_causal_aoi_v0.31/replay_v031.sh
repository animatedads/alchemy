#!/bin/sh
# Repeat v0.31 from FOUR user original MPEG-TS videos (.mkv extension).
# Source files not redistributed. No label/ship ROI feeds the V5V selector.
set -eu
[ "$#" = 5 ] || { echo 'USAGE replay_v031.sh CRUISE_STREAM2 CRUISE_STREAM3 NORMAL_STREAM2 NORMAL_STREAM3 OUTPUT_DIR' >&2;exit 2; }
cruise2=$1;cruise3=$2;baseline2=$3;baseline3=$4;out=$5
mkdir -p "$out";out=$(CDPATH='' cd -- "$out" && pwd)
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
: "${REXX_BIN:=rexx}"
cc -O2 -Wall -Wextra -Werror -o "$out/v5v_causal_aoi" "$root/v5v_causal_aoi.c"
cc -O2 -Wall -Wextra -Werror -o "$out/crop_raw" "$root/crop_raw.c"
cc -O2 -Wall -Wextra -Werror -o "$out/rgb_motion_structure" "$root/rgb_motion_structure.c"
cc -O2 -Wall -Wextra -Werror -o "$out/ship_structure_native" "$root/ship_structure_native.c"
mkdir -p "$out/frames" "$out/crops"
fh="$out/auto_features.psv";th="$out/temporal_features.psv"
printf '%s\n' 'camera|period|frame|pts|rank|source_sha256|v5v_x0|v5v_y0|v5v_x1|v5v_y1|actual_source_x|actual_source_y|actual_source_width|actual_source_height|rgb24_sha256|bright160|bright180|hedge|vedge|mean_luma|proposal_score100|evidence_state' > "$fh"
printf '%s\n' 'camera|period|frame|rank|source_sha256|crop_rgb24_sha256|change5s|change10s|both_changes|dynamic_bright|dynamic_vertical_edges|all_bright|coherent_blocks|total_blocks|state' > "$th"
for period in cruise baseline;do for cam in 2 3;do
 case "$cam:$period" in 2:cruise)in=$cruise2;sw=1280;sh=720;;3:cruise)in=$cruise3;sw=640;sh=360;;2:baseline)in=$baseline2;sw=1280;sh=720;;3:baseline)in=$baseline3;sw=640;sh=360;;esac
 expected=$(awk -F'|' 'NR==2 {sub(/^sha256:/,"",$10);print $10}' "$root/fixtures/${period}_cam${cam}.nodes.psv")
 [ "$(sha256sum "$in"|awk '{print $1}')" = "$expected" ] || { echo "Original video SHA mismatch: $cam $period" >&2;exit 3; }
 ratio=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate -of csv=p=0 "$in" | head -1)
 [ "$ratio" = "$sw,$sh,30/1" ] || { echo "Invalid source dimensions/cadence $ratio" >&2;exit 4; }
 # Nine original source frame indices; ffmpeg select decodes sequentially, no
 # unsafe random seek into the wrongly named MPEG-TS file.
 ffmpeg -nostdin -v error -i "$in" -map 0:v:0 -an -vf "select='eq(n,150)+eq(n,300)+eq(n,450)+eq(n,600)+eq(n,750)+eq(n,900)+eq(n,1050)+eq(n,1200)+eq(n,1350)'" -vsync 0 -pix_fmt rgb24 -f rawvideo -y "$out/frames/${period}_cam${cam}.stack"
 bytes=$((sw*sh*3))
 [ "$(stat -c%s "$out/frames/${period}_cam${cam}.stack")" = "$((9*bytes))" ] || { echo 'Source decoded frame count mismatch' >&2;exit 5; }
 j=0;for frame in 150 300 450 600 750 900 1050 1200 1350;do
 dd if="$out/frames/${period}_cam${cam}.stack" of="$out/frames/${period}_cam${cam}_f${frame}.rgb" bs="$bytes" skip="$j" count=1 status=none
 j=$((j+1))
 done
 rm "$out/frames/${period}_cam${cam}.stack"
 "$out/v5v_causal_aoi" "$root/fixtures/${period}_cam${cam}.nodes.psv" "$root/fixtures/${period}_cam${cam}.v5b" "$root/fixtures/cam${cam}.water_mask.psv" "$out/${period}_cam${cam}_proposals.psv"
 # These rectangles came ONLY from the packed V5V and original 5/10 sec
 # history. Ship-present labels are not passed to the selector.
 tail -n +2 "$out/${period}_cam${cam}_proposals.psv" | while IFS='|' read -r sha frame pts rank x0 y0 x1 y1 lx0 ly0 lx1 ly1 score upper changed edges water state evidence; do
  [ "$sha" = "$expected" ] && [ "$state" = UNCLASSIFIED_CANDIDATE ] && [ "$evidence" = OBSERVED_UNTESTED ] || exit 6
  scale=$((sw/80)); x=$((lx0*scale));y=$((ly0*scale));w=$(((lx1-lx0)*scale));h=$(((ly1-ly0)*scale))
  p=$((frame-150));q=$((frame-300));name="${period}_cam${cam}_f${frame}_rank${rank}"
  current="$out/frames/${period}_cam${cam}_f${frame}.rgb"
  prev="$out/frames/${period}_cam${cam}_f${p}.rgb"
  older="$out/frames/${period}_cam${cam}_f${q}.rgb"
  rgb="$out/crops/$name.rgb"
  "$out/crop_raw" "$current" "$sw" "$sh" "$x" "$y" "$w" "$h" "$rgb" "$bytes"
  digest=$(sha256sum "$rgb"|awk '{print $1}')
  structural=$("$out/ship_structure_native" "$rgb" "$w" "$h")
  case "$structural" in STRUCTURE_V1\|*) :;; *) exit 7;;esac
  texture=$(printf '%s' "$structural"|cut -d'|' -f4-8)
  printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\n' "$cam" "$period" "$frame" "$pts" "$rank" "$expected" "$x0" "$y0" "$x1" "$y1" "$x" "$y" "$w" "$h" "$digest" "$texture" "$score" "$evidence" >> "$fh"
  temporal=$("$out/rgb_motion_structure" "$current" "$prev" "$older" "$sw" "$sh" "$x" "$y" "$w" "$h" "$bytes")
  case "$temporal" in RGB_TEMPORAL_V1\|*) :;; *) exit 8;;esac
  measures=${temporal#RGB_TEMPORAL_V1|}
  printf '%s|%s|%s|%s|%s|%s|%s|%s\n' "$cam" "$period" "$frame" "$rank" "$expected" "$digest" "$measures" "$evidence" >> "$th"
 done
 done;done
[ "$(wc -l < "$fh")" = 61 ] && [ "$(wc -l < "$th")" = 61 ] || { echo 'Incomplete source-selected evidence' >&2;exit 9; }
"$REXX_BIN" "$root/verify_v031.rex" "$fh" "$th" "$out/decisions.psv"
echo 'V031_REPLAY_PASS all four video source digests, 60 V5V-selected original RGB crops and ooRexx admission'
