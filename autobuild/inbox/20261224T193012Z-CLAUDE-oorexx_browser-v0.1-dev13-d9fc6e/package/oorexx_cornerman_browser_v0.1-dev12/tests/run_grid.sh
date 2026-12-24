#!/bin/sh
# run_grid.sh WORKDIR  the browser as a service of the grid emulator, unchanged. ALCHEMY_REPO_ROOT names the repository.
set -e
me=$(cd "$(dirname "$0")/.." && pwd); W=$1; mkdir -p "$W"
E=$(ls -d "$ALCHEMY_REPO_ROOT"/packages/rexxos_grid_emulator_v* | sort -V | tail -1)
export BROWSER_ROOT="$(cd "$me/.." && pwd)" BROWSER_SITE="${TEST_PORT:-18805}" REPO_ROOT="$ALCHEMY_REPO_ROOT" GRID_WORK="$W"
export REXX_PATH="$me/tests/grid:$REXX_PATH"
SITE=$(ls -d "$me"/../oorexx_web_transport_v*/tests/site.py | tail -1)
python3 "$SITE" "$BROWSER_SITE" "$W/site.log" >/dev/null 2>&1 & A=$!
trap 'kill $A 2>/dev/null' EXIT
sleep 1
bash "$E/bin/grid-emulator" "$me/tests/grid/browser.scn" > "$W/grid.log" 2>&1 || { tail -40 "$W/grid.log"; exit 1; }
grep -E "PASS|EXPECT" "$W/grid.log" | tail -4
