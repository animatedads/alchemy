#!/bin/sh
# trial.sh MODEL FOLDER RD|RH|CD|CH REPEATS -- six at a time; a run that was stopped goes on where it was. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
set -eu
i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" jobs/*.txt; i=$((i+1)); done | xargs -P 6 -I{} rexx build.rex "$1" "$2" {}
