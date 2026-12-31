#!/bin/sh
# test_page.sh -- RP01 to RP13: the plugin's page in the real core and a real browser. The core is the one of bin/try.rex.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28.
#   sh tests/test_page.sh [FOLDER FOR PICTURES]    needs ALCHEMY_REPO_ROOT; python3 with playwright and a Chrome or Chromium.
# Without a browser it says so and checks only what needs none: that the page is served and what it is made of.
set -eu
rules=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d /tmp/rules-page.XXXXXX); pics="${1:-}"
[ -z "$pics" ] || { mkdir -p "$pics"; pics=$(cd "$pics" && pwd); }
. "$rules/tests/core_env.sh" > "$W/build.log" 2>&1
( cd "$CM" && RULES_TRY_READER=1 exec rexx tests/with_crypto.rex "$rules/bin/try.rex" "$W/" "$HOLD" "$BRIDGE" "$rules" "$CM" ) > "$W/server.log" 2>&1 &
pid=$!
trap 'touch "$W/stop"; wait $pid 2>/dev/null || true; rm -rf "$W"' EXIT
i=0
while [ ! -s "$W/token" ]; do
  [ ! -s "$W/failed" ] || { cat "$W/failed"; exit 1; }
  kill -0 $pid 2>/dev/null || { echo "the core stopped:"; tail -5 "$W/server.log"; exit 1; }
  i=$((i+1)); [ $i -lt 240 ] || { echo "the core did not start"; exit 1; }; sleep 0.5
done
[ ! -s "$W/failed" ] || { cat "$W/failed"; exit 1; }
python3 "$rules/tests/page_browser.py" "$W" "$rules" "$pics" > "$W/out" 2>&1 || true
cat "$W/out"
grep -q '^PAGE [0-9]* checks, 0 failed' "$W/out"
