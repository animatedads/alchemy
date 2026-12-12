#!/bin/sh
# check_grid_job.sh - Boston Crab as a grid job, reading through the Storage
# Fabric (v0.52). Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#   1. grid/stories_any.data and grid/stories_uk.data are current: made again
#      (grid/make_story_data.rex) they hold the same pins;
#   2. every story bound from its pins reads to the id read_story's
#      Reader~readFile gives from its folder, every lease VERIFIED on
#      foreign.openssl.crypto, no workspace left;
#   3. the store's copy changed after it published: refused, DIGEST_MISMATCH;
#   4. the store's copy changed before it published: refused, NOT_SERVED;
#   5. a pin changed in the data: refused, NOT_SERVED;
#   6. (v0.54) the data split by rows into 2 and 3 parts, as the grid splits
#      it: each part alone gives its readings, together the whole data's.
# Needs the environment of integration.json.
set -e
fails=0
rexx compile.rex . > /dev/null
t=$(mktemp -d)
ANY=". story1b story2 story3 story4 story4b story5 story6 story7 story8 story8a story9 story10 story_mara story_barnaby story_barnaby4 story_pippa story_rosie story_gorgon story_typhoon"
UK="story_access story_barnaby2 story_barnaby3"
rexx grid/make_story_data.rex "$t/any.data" $ANY > /dev/null
rexx grid/make_story_data.rex "$t/uk.data" $UK > /dev/null
cmp -s "$t/any.data" grid/stories_any.data || { echo "FAIL grid/stories_any.data is stale: rexx grid/make_story_data.rex grid/stories_any.data $ANY"; fails=$((fails+1)); }
cmp -s "$t/uk.data" grid/stories_uk.data || { echo "FAIL grid/stories_uk.data is stale: rexx grid/make_story_data.rex grid/stories_uk.data $UK"; fails=$((fails+1)); }
rexx tests/check_grid_job.rex grid/stories_any.data || fails=$((fails+1))
rexx tests/check_grid_job.rex grid/stories_uk.data || fails=$((fails+1))
rexx tests/check_grid_job.rex grid/stories_uk.data parts || fails=$((fails+1))
rexx tests/check_grid_job.rex grid/stories_uk.data stale || fails=$((fails+1))
rexx tests/check_grid_job.rex grid/stories_uk.data moved || fails=$((fails+1))
# the first story's story pin: its digest's first hex digit changed
awk '/^##BOSTON-STORY## / && !d { for (i = 3; i <= NF; i++) if (substr($i, 1, 6) == "story=") { p = index($i, "@sha256:") + 8; h = substr($i, p, 1); $i = substr($i, 1, p - 1) (h == "0" ? "1" : "0") substr($i, p + 1) } d = 1 } { print }' grid/stories_uk.data > "$t/pin.data"
cmp -s "$t/pin.data" grid/stories_uk.data && { echo "FAIL the pin was not changed"; fails=$((fails+1)); }
if rexx tests/check_grid_job.rex "$t/pin.data" > "$t/out.txt" 2>&1; then
  echo "FAIL a changed pin was still read"; fails=$((fails+1))
elif grep -q "NOT_SERVED" "$t/out.txt"; then
  echo "PASS pin: refused, the store holds no such ref"
else
  echo "FAIL pin: $(head -3 "$t/out.txt")"; fails=$((fails+1))
fi
rm -rf "$t" /tmp/boston-fabric-*
if [ $fails -gt 0 ]; then echo "FAIL grid job: $fails"; exit 1; fi
echo "PASS grid job (data current; 23 stories read through Storage Fabric equal read_story; split by rows as the grid splits; stale, moved and changed pins refused)"
