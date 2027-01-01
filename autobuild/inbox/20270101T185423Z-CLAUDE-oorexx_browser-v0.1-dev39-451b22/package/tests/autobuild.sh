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
t transport;   sh oorexx_web_transport_v0.1-dev15/tests/run.sh
t engine;      sh oorexx_js_engine_v0.9-dev20/tests/run.sh
t browser;     sh oorexx_web_browser_v0.1-dev31/tests/run.sh
# XTP for the proxy test: built in a folder of its own, as oorexx_cornerman_proxy's own test does
X=$(mktemp -d); chmod 755 "$X"; out=$(mktemp); trap 'rm -rf "$X"; rm -f "$out"' EXIT
t xtp;         cp -r "$ALCHEMY_REPO_ROOT/packages/oorexx_xtp_v0.1-dev38" "$X/xtp"
[ -n "${OOREXX_INCLUDE:-}" ] || OOREXX_INCLUDE=$(dirname "$(dirname "$(readlink -f "$(command -v rexx)")")")/include
make -C "$X/xtp" -j2 OOREXX_INCLUDE="$OOREXX_INCLUDE" OPERATIONAL_PLANNER_DIR="$ALCHEMY_REPO_ROOT/packages/oorexx_operational_degradation_planner_v0.1-dev5" lib/liboorexx_xtp_native.so bin/xtp-admin > "$X/make.log" 2>&1 || { tail -30 "$X/make.log"; echo "FAIL XTP did not build"; exit 1; }
XTP_HOME="$X/xtp"; export XTP_HOME
t cornerman
sh oorexx_cornerman_browser_v0.1-dev36/tests/run.sh > "$out" 2>&1 || { cat "$out"; exit 1; }
cat "$out"
for must in "PASS test_searches" "PASS test_session" "PASS test_host" "PASS unit_core" "PASS unit_own" "PASS test_umi" "GRID SCENARIO PASS" "PASS test_proxy tcp" "PASS test_proxy xtp"; do
  grep -q "^$must" "$out" || { echo "FAIL no line: $must"; exit 1; }
done
t end; echo "PASS oorexx_browser v0.1-dev39"
