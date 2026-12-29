#!/bin/sh
# trial.sh MODEL FOLDER D|H REPEATS -- asks all conversations of a part, eight at a time. A run that was stopped goes on where it was.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
set -eu
i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" talks/talks.txt; i=$((i+1)); done | xargs -P 8 -I{} rexx trial.rex "$1" "$2" {}
