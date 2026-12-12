#!/bin/sh
set -eu
: "${REPO_ROOT:?Alchemy repository required}"
root=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cat "$root/code/ConceptEmphasis.cls" > "$tmp/EmphasisFold.cls"
sed '/^::requires /d' "$root/tests/EmphasisFold.cls" >> "$tmp/EmphasisFold.cls"
cp "$root/tests/grid/words.txt" "$root/tests/grid/emphasis.scn" "$tmp/"
# Dynamic package source must load before the emulator can schedule it.
rexx "$root/tests/test_dynamic.rex" "$tmp/EmphasisFold.cls" "$tmp/words.txt"
GRID_CLOCK=VIRTUAL "$REPO_ROOT/packages/rexxos_grid_emulator_v0.1-dev17/bin/grid-emulator" "$tmp/emphasis.scn"
