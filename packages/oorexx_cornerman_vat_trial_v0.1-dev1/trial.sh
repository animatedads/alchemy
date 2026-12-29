#!/bin/sh
# trial.sh MODEL FOLDER VD|VH REPEATS -- six at a time; goes on where it was. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
set -eu
i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" jobs/vat.txt; i=$((i+1)); done | xargs -P 6 -I{} rexx sell.rex "$1" "$2" {}
