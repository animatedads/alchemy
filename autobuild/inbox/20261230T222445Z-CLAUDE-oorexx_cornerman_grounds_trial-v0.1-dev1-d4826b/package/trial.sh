#!/bin/sh
# trial.sh MODEL FOLDER GD|GH REPEATS [none] -- six at a time; goes on where it was.
# Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30, after trial.sh of the judgement trial by Claude (Opus 5.6).
set -eu
i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" jobs/grounds.txt; i=$((i+1)); done | xargs -P 6 -I{} rexx ask.rex "$1" "$2" {} ${5:-}
