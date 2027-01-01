#!/bin/sh
# Autobuild's test: everything but the terminal test of the panel, which needs python's pyte.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 December 2026.
set -eu
: "${ALCHEMY_REPO_ROOT:?must name a clone of main: the plugin is tested in the real Cornerman core}"
cd "$(dirname "$0")/.."; WEB_HOME=$PWD; export WEB_HOME; . ./env.sh
t() { echo "== $1 $(date +%T)"; }
t interpreter; rexx -v 2>&1 | head -1
t boundaries;  rexx tests/check_boundaries.rex
t url;         rexx oorexx_web_url_v0.1-dev2/tests/test_url.rex
t transport;   sh oorexx_web_transport_v0.1-dev13/tests/run.sh
t engine;      sh oorexx_js_engine_v0.9-dev18/tests/run.sh
t browser;     sh oorexx_web_browser_v0.1-dev26/tests/run.sh
t cornerman;   out=$(mktemp); trap 'rm -f "$out"' EXIT
sh oorexx_cornerman_browser_v0.1-dev30/tests/run.sh > "$out" 2>&1 || { cat "$out"; exit 1; }
cat "$out"
for must in "PASS test_searches" "PASS test_session" "PASS test_host" "PASS unit_core" "PASS unit_own" "PASS test_umi" "GRID SCENARIO PASS"; do
  grep -q "^$must" "$out" || { echo "FAIL no line: $must"; exit 1; }
done
t end; echo "PASS oorexx_browser v0.1-dev33"
