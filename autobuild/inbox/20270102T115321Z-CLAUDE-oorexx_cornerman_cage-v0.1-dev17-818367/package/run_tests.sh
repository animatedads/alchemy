#!/bin/sh
# run_tests.sh - the design by itself, then the tools with real, sealed networks.  Architecture: Tom Dyer.  Claude (Opus 5.6)
CC_HOME=$(cd "$(dirname "$0")" && pwd); export CC_HOME; . "$CC_HOME/bin/env.sh" || exit 2; cd "$CC_HOME" || exit 2; T=$(mktemp -d); BAD=0
rexx tests/design.rex "$CC_HOME/cards" > "$T/design" 2>&1; cat "$T/design"; grep -q '^45 of 45 passed' "$T/design" || BAD=1
rexx tests/sheet.rex "$CC_HOME/cards" "$CC_HOME/examples" > "$T/sheet" 2>&1; cut -c1-300 "$T/sheet"; grep -q '^44 of 44 passed' "$T/sheet" || BAD=1
rexx tools/make_manifest.rex plugin/cage > "$T/m.json" 2>&1; cmp -s "$T/m.json" plugin/cage/cornerman.plugin.json && echo "   ok    the manifest is what the tool makes" || { echo "   FAILED the manifest"; BAD=1; }
rexx tools/make_manifest.rex plugin/cage surface > "$T/s" 2>&1; m=0; while read -r l; do grep -qF "$l" plugin/cage/CageSurface.cls || m=1; done < "$T/s"; [ $m = 0 ] && [ -s "$T/s" ] && echo "   ok    the surface has a method for each tool" || { echo "   FAILED the surface lacks a method for a tool (dev6: found when cage.user had none)"; BAD=1; }
if sh bin/sealed.sh true 2>/dev/null; then
  mkdir "$T/run"; chmod 711 "$T"; rexx bin/keeper.rex "$T/run" 4 > "$T/keeper" 2>&1 & k=$!
  rexx tests/service.rex "$CC_HOME" "$T/run" > "$T/service" 2>&1; cut -c1-300 "$T/service"; grep -q '^71 of 71 passed' "$T/service" || { BAD=1; tail -5 "$T/keeper"; }
  rexx tests/match.rex "$CC_HOME" "$T/run" > "$T/match" 2>&1; cut -c1-400 "$T/match"; grep -q '^43 of 43 passed' "$T/match" || { BAD=1; tail -5 "$T/keeper"; }
  rexx tests/web.rex "$CC_HOME" "$T/run" > "$T/web" 2>&1; cut -c1-400 "$T/web"; grep -q '^37 of 37 passed' "$T/web" || { BAD=1; tail -5 "$T/keeper"; }
  rexx tests/site.rex "$CC_HOME" "$T/run" > "$T/site" 2>&1; cut -c1-400 "$T/site"; grep -q '^20 of 20 passed' "$T/site" || { BAD=1; tail -5 "$T/keeper"; }
  rexx tests/unit.rex "$CC_HOME" "$T/run" > "$T/unit" 2>&1; cut -c1-400 "$T/unit"; grep -q '^18 of 18 passed' "$T/unit" || { BAD=1; tail -5 "$T/keeper"; }; : > "$T/run/keeper.stop"; wait $k
  if python3 -c 'from playwright.sync_api import sync_playwright as s
with s() as p: p.chromium.launch().close()' 2>/dev/null; then
    port=$((21000 + $$ % 9000)); HOME=$T sh run_page.sh $port "$T/page" > "$T/out" 2>&1 & q=$!; for i in $(seq 60); do grep -q '#' "$T/out" && break; sleep 0.5; done
    timeout 500 python3 tests/browser.py "$(sed -n 's/^Steel Cage: //p' "$T/out")" "$T" > "$T/browser" 2>&1; cut -c1-300 "$T/browser"; grep -q '^51 of 51 passed' "$T/browser" || BAD=1; kill $q; wait $q 2>/dev/null
  else echo "NOT TESTED: the page in a browser; there is no Playwright here"; fi
else echo "NOT TESTED: this system does not let a process be sealed, so no network starts"; fi
[ $BAD = 0 ] && echo "ALL PASS"; rm -rf "$T"; exit $BAD
