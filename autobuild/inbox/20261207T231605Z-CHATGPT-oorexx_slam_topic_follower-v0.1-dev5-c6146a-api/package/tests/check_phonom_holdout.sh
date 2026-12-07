#!/bin/sh
# Actual published held-out rows from the Phonom dev4 package; no target
# leakage or changes to their test. The two-word history must stay neutral.
set -eu
: "${PHONOM4_ROOT:?Phonom dev4 root required}"
here=$PWD
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT HUP INT TERM
cd "$PHONOM4_ROOT"
printf '%s  %s\n' 767318e3a144439f1b4113196c6d646be8ecb365d292b9fa556fa1c7bb496882 tests/heldout-gb.tsv | sha256sum -c --quiet -
export REXX_PATH="$here:$PHONOM4_ROOT/src"
rexx tests/topic_heldout.rex "$here" > "$tmp"
cat "$tmp"
grep -Fx 'TOPIC_HELDOUT_SAMPLES=480' "$tmp"
awk '
  $1=="T9_PREFIX3" {if($2!=316 || $3!=412 || $4!=$2 || $5!=$3) exit 1; seen++}
  $1=="T9_FULL" {if($2!=467 || $3!=480 || $4!=$2 || $5!=$3) exit 1; seen++}
  $1=="PHONE2" {if($2!=323 || $3!=415 || $4!=$2 || $5!=$3) exit 1; seen++}
  END {if(seen!=3) exit 1}
' "$tmp"
