#!/bin/sh
# fetch_au.sh FOLDER -- the pages of the Australian Working Tariff, one a second. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
# After it: htm2tsv.py FOLDER ROWS; build_au.rex ROWS data data/au DAY; write data/au/list.txt; tests/judge_au.py FOLDER N SEED DAY.
# The countries of each agreement and the last days of the duties on Russia, Belarus and Ukraine stand in build_au.rex: compare them with the Border Force's pages.
set -eu; d="$1"; g=$(dirname "$0")/g.sh; mkdir -p "$d"; T=https://www.abf.gov.au/importing-exporting-and-manufacturing/tariff-classification/current-tariff
for s in i ii iii iv v vi vii viii ix x xi xii xiii xiv xv xvi xvii xviii xix xx xxi; do sh "$g" "$T/schedule-3/section-$s" "$d/sec-$s.html"
  grep -o "schedule-3/section-$s/chapter-[0-9]*" "$d/sec-$s.html" | sort -u | while read -r u; do sh "$g" "$T/$u" "$d/ch-$(basename "$u").html"; done; done
for s in 1 4a 5 6 6a 7 8 8a 8b 9 9a 10 10a 11 12 13 14 14-2 14-3 15 16; do sh "$g" "$T/schedule-$s" "$d/sch-$s.html"; done
