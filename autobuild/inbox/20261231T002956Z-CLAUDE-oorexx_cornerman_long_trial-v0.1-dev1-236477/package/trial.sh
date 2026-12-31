#!/bin/sh
# trial.sh MODEL FOLDER REPEATS [none] -- day 1 for all runs, then day 2, and so on to day 5; six at a time; goes on where it was.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31.
set -eu
for day in 1 2 3 4 5; do
  i=1; while [ $i -le "$3" ]; do sed -n "s/^== \(LH[0-9]*\) .*/\1.$i/p" jobs/long.txt; i=$((i+1)); done | xargs -P 6 -I{} rexx ask.rex "$1" "$2" {} $day ${4:-}
done
