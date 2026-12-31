#!/bin/bash
# emulator_full.sh EMULATOR_FOLDER -- the whole suite of the grid emulator, parts A and B: about 65 minutes.  Claude (Opus 5.6)
#   Autobuild refuses an emulator whose tests/FULL_RUN.txt does not name this very tree.  So: finish every file first, then this, then copy
#   $BENCH/logs/FULL_RUN.txt to tests/FULL_RUN.txt, and change nothing but *.md after it.
#   . env.sh first; with other unpublished packages also: export REPO_ROOT=$(bash tools/overlay.sh ...).   Start it in the background with setsid.
#   Ready when $BENCH/logs/full.log has two lines, PART A rc 0 and PART B rc 0.
ulimit -c 0; : "${BENCH:?. env.sh first}"; PKG=$(cd "$1" && pwd); T=$BENCH/logs; mkdir -p "$BENCH/tmp"; rm -f "$T/full.log" "$T/FULL_RUN.txt"
export GRID_FULL_RUN_RECORD=$T/FULL_RUN.txt TMPDIR=$BENCH/tmp
for p in A B; do GRID_PART=$p bash "$PKG/tests/run_tests.sh" > "$T/full$p.log" 2>&1; echo "PART $p rc $?" >> "$T/full.log"; done
