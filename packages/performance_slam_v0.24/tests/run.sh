#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
base=../performance_slam_v0.23
old="$base/performance_slam_v0.22_semantic_performer/report"
new="$base/performance_slam_v0.23_gesture_preparation/report"
out=${1:-evidence}
mkdir -p "$out"
audit() { rexx code/audit_plan.rex "$1" "$out/$2.json"; }
audit "$old/ph_plan.json" ph_semantic_v022
audit "$old/ph_acoustic_only_plan.json" ph_acoustic_v022
audit "$old/an_plan.json" an_semantic_v022
audit "$old/an_acoustic_only_plan.json" an_acoustic_v022
audit "$new/ph_plan.json" ph_semantic_v023
jq -e '.summary | .cueCount==14 and .uniquePrincipalClips==13 and .principalReuseCount==1 and .exactRequestedShapeCount==14 and .nominalHoldMs==10240 and .preparationMs==2080' "$out/ph_semantic_v023.json" >/dev/null
jq -e '.summary | .exactRequestedShapeCount==4 and .uniquePrincipalClips==14 and .preparationMs==0' "$out/ph_acoustic_v022.json" >/dev/null
jq -e '.summary | .exactRequestedShapeCount==10 and .uniquePrincipalClips==4' "$out/an_semantic_v022.json" >/dev/null
jq -e '.summary | .exactRequestedShapeCount==6 and .uniquePrincipalClips==4' "$out/an_acoustic_v022.json" >/dev/null
jq -e '.summary | .nominalHoldMs==12320 and .exactRequestedShapeCount==14' "$out/ph_semantic_v022.json" >/dev/null
echo 'PASS: five frozen-plan comparisons'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
jq '[.[]|if .index==2 then .referenceClip="pw-g52"|.sourceHandShape="open" else . end]' "$old/ph_plan.json" > "$tmp/reused.json"
rexx code/audit_plan.rex "$tmp/reused.json" "$tmp/reused-out.json"
jq -e '.summary.adjacentPrincipalReuseCount==1 and .summary.principalReuseCount==2' "$tmp/reused-out.json" >/dev/null
jq '[.[]|if .index==2 then .referenceClip="pw-g52"|.shape="point" else . end]' "$old/ph_plan.json" > "$tmp/mismatch.json"
rexx code/audit_plan.rex "$tmp/mismatch.json" "$tmp/mismatch-out.json"
jq -e '.summary.reuseWithChangedRequestedShape==1 and .summary.otherShapeMismatchCount==1' "$tmp/mismatch-out.json" >/dev/null
echo 'PASS: repeat and mismatch positive controls'
for filter in '[.[]|if .index==2 then .startMs=0 else . end]' '[.[]|if .index==1 then .activeMs=99999 else . end]' '[.[]|if .index==1 then .shape="unknown" else . end]' '[.[]|if .index==1 then .preparationMs=5000 else . end]' '[.[]|if .index==1 then del(.referenceClip) else . end]'; do
 jq "$filter" "$old/ph_plan.json" > "$tmp/bad.json"
 if rexx code/audit_plan.rex "$tmp/bad.json" "$tmp/bad-out.json"; then echo 'FAIL: bad plan accepted'; exit 1; fi
 test ! -e "$tmp/bad-out.json"
done
echo 'PASS: five malformed-plan negative controls'
