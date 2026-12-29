#!/bin/sh
# trial.sh MODEL FOLDER JD|JH|VH REPEATS [none] -- six at a time; goes on where it was. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29.
set -eu
f=jobs/judge.txt; case "$3" in V*) f=jobs/vat.txt;; esac
i=1; while [ $i -le "$4" ]; do sed -n "s/^== \($3[0-9]*\) .*/\1.$i/p" $f; i=$((i+1)); done | xargs -P 6 -I{} rexx ask.rex "$1" "$2" {} ${5:-}
