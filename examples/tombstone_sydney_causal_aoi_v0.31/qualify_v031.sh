#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
: "${REXX_BIN:=rexx}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT INT TERM HUP
"$REXX_BIN" "$root/verify_v031.rex" "$root/evidence/auto_features.psv" "$root/evidence/temporal_features.psv" "$tmp/out.psv" > "$tmp/positive.log"
[ "$(wc -l < "$tmp/out.psv")" = 61 ] || exit 5
cc -O2 -Wall -Wextra -Werror -o "$tmp/v5v_causal_aoi" "$root/v5v_causal_aoi.c"
n=0
check_rexx(){
 if "$REXX_BIN" "$root/verify_v031.rex" "$tmp/image.psv" "$tmp/motion.psv" "$tmp/out.psv" > "$tmp/reject.log" 2>&1;then
  echo "CORRUPTION_WRONGLY_ADMITTED $1" >&2;exit 10
 fi
 grep -q 'V031_EVIDENCE_REJECT:' "$tmp/reject.log" || { echo "missing reason on $1";cat "$tmp/reject.log";exit 11; }
 n=$((n+1)); echo "REJECTED_$n $1"
}
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/OBSERVED_UNTESTED$/TESTED/' "$tmp/image.psv"; check_rexx promoted_image
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/OBSERVED_UNTESTED$/TESTED/' "$tmp/motion.psv";check_rexx promoted_motion
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/6b180a1d9779a22dd770b8081a29d40c477b3b2e1f99e9b233b38be804838830/0000000000000000000000000000000000000000000000000000000000000000/' "$tmp/image.psv";check_rexx bogus_source
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/|450|16.400000|/|450|19.400000|/' "$tmp/image.psv";check_rexx bogus_pts
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/|640|288|256|256|/|641|288|256|256|/' "$tmp/image.psv";check_rexx shifted_pixel_box
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '$d' "$tmp/image.psv";check_rexx missing_image
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -n '2p' "$tmp/image.psv" >> "$tmp/image.psv";check_rexx duplicate_image
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/c54f6ada946c40615245d655f428c45a1dca3a1d5850cb58eba57453875f742d/0000000000000000000000000000000000000000000000000000000000000000/' "$tmp/motion.psv";check_rexx unmatched_rgb_hash
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '2s/0.02600098/0.99999999/' "$tmp/motion.psv";check_rexx impossible_overlap
cp "$root/evidence/auto_features.psv" "$tmp/image.psv";cp "$root/evidence/temporal_features.psv" "$tmp/motion.psv"
sed -i '1s/source_sha256/video_id/' "$tmp/image.psv";check_rexx schema_tamper
# Native packed payload corruption and source-frame chronology tests
src="$root/fixtures/cruise_cam2"
mask="$root/fixtures/cam2.water_mask.psv"
cp "$src.v5b" "$tmp/blob.v5b"; cp "$src.nodes.psv" "$tmp/nodes.psv";cp "$mask" "$tmp/mask.psv"
check_native(){
 if "$tmp/v5v_causal_aoi" "$tmp/nodes.psv" "$tmp/blob.v5b" "$tmp/mask.psv" "$tmp/native_out.psv" > "$tmp/native.log" 2>&1;then
  echo "NATIVE_CORRUPTION_ADMITTED $1" >&2;exit 13
 fi
 grep -q 'CAUSAL_AOI_FAIL' "$tmp/native.log" || { cat "$tmp/native.log";exit 14; }
 n=$((n+1));echo "REJECTED_$n $1"
}
# typed authority on a source node
sed -i '2s/OBSERVED_UNTESTED/TESTED/' "$tmp/nodes.psv";check_native native_promoted_source
cp "$src.nodes.psv" "$tmp/nodes.psv"
sed -i '2s/KEYFRAME/DELTA/' "$tmp/nodes.psv";check_native native_invalid_keyframe
cp "$src.nodes.psv" "$tmp/nodes.psv"
sed -i '3s/|1|/|999|/' "$tmp/nodes.psv";check_native native_frame_chronology
cp "$src.nodes.psv" "$tmp/nodes.psv"
truncate -s -5 "$tmp/blob.v5b";check_native native_truncated_V5V
cp "$src.v5b" "$tmp/blob.v5b"
sed -i '2s/PROVISIONAL_WATER_MOVEMENT_ONLY/TESTED/' "$tmp/mask.psv";check_native native_invalid_mask
[ "$n" = 15 ] || { echo "Wrong negative count $n";exit 15; }
cat "$tmp/positive.log"
echo "V031_NEGATIVE_TESTS_PASS $n/$n"
