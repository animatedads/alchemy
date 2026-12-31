#!/bin/sh
# check_presubmit_gate.sh - the pre-submit gate passes on this package and
# fails where it should (v0.49). Architecture: Tom Dyer. Code: Claude (Opus 5.5).
#   1. verify . passes (the gate ran on this code);
#   2. a planted routine that hand-rolls SHA-256 fails;
#   3. any file edited after the gate ran fails (v0.50: the package SHA-256);
#   3a. a class whose source changed without a module_version bump fails (v0.50);
#   4. no PRESUBMIT_GATE.json fails;
#   5. a build product listed in MANIFEST.sha256 fails (v0.52).
# Needs ALCHEMY_REPO_ROOT and the environment of integration.json.
fails=0
rexx tools/presubmit_gate.rex verify . || { echo "FAIL the gate does not verify on this package"; fails=$((fails+1)); }
t=$(mktemp -d)
expect_fail () {
  if rexx tools/presubmit_gate.rex verify "$1" > "$t/out.txt" 2>&1; then
    echo "FAIL $2: the gate passed"; fails=$((fails+1))
  else
    echo "gate refused, as it should: $2 ($(grep 'FAIL' "$t/out.txt" | head -1 | cut -c16-))"
  fi
}
cp -r . "$t/planted"
printf '::routine plantedSha256\n  use arg m\n  return c2x(m)\n' > "$t/planted/planted.cls"
expect_fail "$t/planted" "a hand-rolled SHA-256"
cp -r . "$t/edited"
echo "/* edited after the gate ran */" >> "$t/edited/read_story.rex"
expect_fail "$t/edited" "a file edited after the gate ran"
# v0.50: a class whose source changed without a module_version bump
cp -r . "$t/unbumped"
# v0.60: plant in a class file this release did not change (against the
# newest published Boston, which the gate compares with); realiser.cls was
# the fixed choice until v0.60 bumped the Realiser itself
mine=$(sed -n 's/.*"version": "\([^"]*\)".*/\1/p' integration.json | head -1)
prev=$(ls -d "$ALCHEMY_REPO_ROOT"/packages/oorexx_slam_bostoncrab_v* 2>/dev/null | grep -v "_v$mine\$" | sort -V | tail -1)
plant=''
# v0.74: claims.cls added, and boston_crypto.cls taken out: it holds routines
# and no class, so a change in it is never a class changed without a bump
# (v0.74 changed the other four, and the check then planted in it and failed)
for f in realiser.cls reading.cls story_rules.cls BostonMcp.cls claims.cls; do
  if [ -n "$prev" ] && [ -f "$prev/$f" ] && cmp -s "$f" "$prev/$f"; then plant=$f; break; fi
done
if [ -z "$plant" ]; then echo "FAIL no class file unchanged since $prev to plant in"; fails=$((fails+1)); plant=realiser.cls; fi
sed -i '0,/^::method/{s/^::method/\/* changed without a version bump *\/\n::method/}' "$t/unbumped/$plant"
if rexx tools/presubmit_gate.rex verify "$t/unbumped" 2>&1 | grep -q "changed without a module_version bump"; then
  echo "gate refused, as it should: a class changed without a module_version bump"
else
  echo "FAIL a class changed without a module_version bump: not named"; fails=$((fails+1))
fi
# v0.52: a build product shipped (v0.51 shipped 66)
cp -r . "$t/product"
echo "0000000000000000000000000000000000000000000000000000000000000000  ./story10/concepts.words" >> "$t/product/MANIFEST.sha256"
if rexx tools/presubmit_gate.rex verify "$t/product" 2>&1 | grep -q "build product ./story10/concepts.words\|build product story10/concepts.words"; then
  echo "gate refused, as it should: a build product in the manifest"
else
  echo "FAIL a build product in the manifest: not named"; fails=$((fails+1))
fi
cp -r . "$t/nogate"
rm -f "$t/nogate/PRESUBMIT_GATE.json"
expect_fail "$t/nogate" "no gate record"
rm -rf "$t"
if [ $fails -gt 0 ]; then echo "FAIL presubmit gate: $fails"; exit 1; fi
echo "PASS presubmit gate (passes here, refuses hand-rolled crypto, late edits, unbumped classes, build products and a missing record)"
