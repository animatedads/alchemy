#!/bin/sh
# run_tests.sh - Ringside in Cornerman: the manifest and the copied desk (RP10), then the plugin in the real core with the
# real browser plugin (tests/run_core.sh, 18 checks) and with the real cage builder and the real brand plugin (tests/run_cage.sh, 41 checks).  dev2 needs core v0.1-dev45.  Architecture: Tom Dyer.  Claude (Fable 5.2), 30 Dec 2026.
# It needs ALCHEMY_REPO_ROOT. The newest oorexx_browser and oorexx_ringside in the estate are used; pins: BROWSER_HOME, RINGSIDE_HOME.
H=$(cd "$(dirname "$0")" && pwd); cd "$H" || exit 2; Q="${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT}/packages"; BAD=0
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
BROWSER_HOME=${BROWSER_HOME:-$(ls -d "$Q"/oorexx_browser_v* | sort -V | tail -1)}; export BROWSER_HOME
[ -d "$BROWSER_HOME" ] || { echo "FAILED no oorexx_browser in $Q"; exit 1; }
echo "== browser $(basename "$BROWSER_HOME")"
# 1. the manifest is what the tool makes from RpTools, and the surface has a method for each tool
( REXX_PATH="$H/plugin/ringside:$Q/oorexx_crypto_v0.8.5/src:$Q/runtime_reference_v0.4/src:$Q/oorexx_foreign_runtime_v0.22.6/rexx${REXX_PATH:+:$REXX_PATH}"; LD_LIBRARY_PATH="$Q/oorexx_foreign_runtime_v0.22.6/build:$Q/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export REXX_PATH LD_LIBRARY_PATH; rexx tools/make_manifest.rex plugin/ringside > "$T/m.json" )
if cmp -s "$T/m.json" plugin/ringside/cornerman.plugin.json && python3 -c "
import json,sys,re
d=json.load(open(sys.argv[1])); s=open(sys.argv[2]).read()
assert len(d['tools'])==15 and d['placement']=='CORE_MI' and len(d['requires']['tools_optional'])==14 and 'tools' not in d['requires']
for t in d['tools']: assert re.search(r'::method tool_'+t['name'].split('.')[1]+r' protected', s), t['name']
" "$T/m.json" plugin/ringside/RpSurface.cls; then echo "   ok    RP10 the manifest is what the tool makes, and the surface has a method for each of its 15 tools"; else echo "   FAILED RP10 the manifest"; BAD=1; fi
# 2. the desk in the plugin's folder is oorexx_ringside's, unchanged (when a version with these files is in the estate)
R=${RINGSIDE_HOME:-$(ls -d "$Q"/oorexx_ringside_v* 2>/dev/null | sort -V | tail -1)}; same=1
if [ -n "$R" ] && grep -q 'tool_inorder' "$R/src/RsWriter.cls" 2>/dev/null; then
  for f in RsWriter RsView RsBook RsPrint RsSpeech; do cmp -s "$R/src/$f.cls" "plugin/ringside/$f.cls" || same=0; done
  if [ $same = 1 ]; then echo "   ok    the desk is $(basename "$R"), unchanged"; else echo "   FAILED the desk differs from $(basename "$R")"; BAD=1; fi
else echo "   NOT TESTED the desk against oorexx_ringside: no version with these files is in the estate"; fi
# 2b. the desk alone, with a product that refuses on demand (RC22, RC24), and a long book for Brand (RP20)
sh tests/run_replay.sh > "$T/r" 2>&1; grep -E "^   |passed|rror" "$T/r"; grep -q "^22 of 22 passed" "$T/r" || { echo "   FAILED the replay"; BAD=1; }
# 3. in the real core
WEB_HOME=$BROWSER_HOME; export WEB_HOME; . "$BROWSER_HOME/env.sh"
sh tests/run_core.sh "$T" > "$T/o" 2>&1; rc=$?; grep -E '^RP[0-9]+ |^== |unit_ringside|TEST DIED|^  ' "$T/o"
[ $rc = 0 ] && grep -q '^PASS unit_ringside (18 checks)' "$T/o" || { BAD=1; tail -20 "$T/o"; }
# 4. in the real core with the real cage builder: a manual and a recovery plan of a system in a Steel Cage (RC01 to RC10)
sh tests/run_cage.sh > "$T/c" 2>&1; rc=$?; cat "$T/c"; [ $rc = 0 ] && grep -q '^41 passed, 0 failed' "$T/c" || BAD=1
[ $BAD = 0 ] && echo "ALL PASS"; exit $BAD
