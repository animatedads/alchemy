#!/bin/sh
# trial.sh MODEL FOLDER SD|SH REPEATS [none] -- day 1 for all, then day 2 for all; six at a time; goes on where it was.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30.
set -eu
for day in 1 2; do
  i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" jobs/matters.txt; i=$((i+1)); done | xargs -P 6 -I{} rexx ask.rex "$1" "$2" {} $day ${5:-}
done
