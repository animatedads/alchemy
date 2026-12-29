#!/bin/sh
# run_page.sh [PORT] [FOLDER] - build and run a Steel Cage in your browser, on your own computer.  Architecture: Tom Dyer.  Claude (Opus 5.6)
# Needs ooRexx, Python 3 (for the seal only) and ALCHEMY_REPO_ROOT, the clone of the estate.  Open the address that it prints.  Ctrl-C ends all.
CC_HOME=$(cd "$(dirname "$0")" && pwd); export CC_HOME; . "$CC_HOME/bin/env.sh" || exit 2
port=${1:-7490}; folder=${2:-$HOME/.cornerman-cage}; mkdir -p "$folder/logs"; run=$folder/run; mkdir -p "$run"
rexx "$CC_HOME/bin/keeper.rex" "$run" "${CAGE_MOST:-4}" > "$folder/logs/keeper.log" 2>&1 & k=$!
rexx "$CC_HOME/tools/cage_page.rex" "$port" "$folder" & p=$!
end() { trap - INT TERM EXIT; : > "$run/keeper.stop"; kill $p 2>/dev/null; wait $k 2>/dev/null; exit 0; }
trap end INT TERM EXIT; wait $p
