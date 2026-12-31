#!/bin/sh
# walk.sh -- one complaint through the real Cornerman core with the plugins rules, effects, cases, sheet and grounds, on this computer only.
#   sh bin/walk.sh [FOLDER]     the folder must be new or empty; without one, a new one in /tmp
# Needs: Linux, ooRexx, curl, openssl and the repository of the estate (ALCHEMY_REPO_ROOT, or this package in its packages/).
# It reads nothing of a real node, listens on this computer only, sends nothing to anybody, and stops by itself.
# It deletes nothing: the folder stays, readable by you alone. The keys in it were made for this run and open nothing once it has stopped.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29; dev3: Claude (Sonnet 5.6), 2026-12-31.
set -eu
me=$(cd "$(dirname "$0")/.." && pwd); root="${ALCHEMY_REPO_ROOT:-$(cd "$me/../.." && pwd)}"; P="$root/packages"; export ALCHEMY_REPO_ROOT="$root"
CASES="${CASES_PLUGIN:-$P/oorexx_cornerman_cases_v0.1-dev6}"; EFFECTS="${EFFECTS_PLUGIN:-$P/oorexx_cornerman_effects_v0.1-dev8}"; RULES="${RULES_PLUGIN:-$P/oorexx_cornerman_rules_v0.1-dev27}"; SECURITY="${SECURITY_MODEL:-$P/security_effect_v0.15.1}"
SHEET="${SHEET_PLUGIN:-$P/oorexx_cornerman_sheet_v0.1-dev3}"; GROUNDS="${GROUNDS_PLUGIN:-$P/oorexx_cornerman_grounds_v0.1-dev10}"; THOUGHT="$P/oorexx_reasoned_thought_v0.2-dev7"
for x in "$CASES" "$EFFECTS" "$RULES" "$SECURITY" "$SHEET" "$GROUNDS" "$THOUGHT" "$P/oorexx_cornerman_v0.1-dev44"; do [ -d "$x" ] || { echo "not there: $x"; echo "Set ALCHEMY_REPO_ROOT to the folder of the repository, and pull it."; exit 1; }; done
for x in rexx curl openssl timeout sha256sum; do command -v $x >/dev/null || { echo "$x is not on this computer"; exit 1; }; done
if [ $# -gt 0 ]; then mkdir -p "$1"; W=$(cd "$1" && pwd); [ -z "$(ls -A "$W")" ] || { echo "$W is not empty"; exit 1; }; else W=$(mktemp -d /tmp/cornerman-walk.XXXXXX); fi
chmod 700 "$W"; umask 077; printf 2026-12-29T09:00:00Z > "$W/clock"
export EFFECTS_PLUGIN="$EFFECTS" RULES_PLUGIN="$RULES"; rules="$CASES"; echo "starting the core ... (log: $W/server.log)"
. "$CASES/tests/core_env.sh" > "$W/build.log" 2>&1
export REXX_PATH="$REXX_PATH:$SECURITY/src:$THOUGHT/src:$P/institutional_policy_v0.8/src"
( cd "$CM" && exec rexx tests/with_crypto.rex "$me/bin/serve.rex" "$W/" "$HOLD" "$BRIDGE" "$CM" "$RULES" "$EFFECTS" "$CASES" "$SHEET" "$GROUNDS" ) > "$W/server.log" 2>&1 &
pid=$!
trap 'touch "$W/stop"; wait $pid 2>/dev/null || true; echo "Stopped. The folder of this run is $W"' EXIT
trap 'exit 1' INT TERM
i=0; while [ ! -s "$W/token" ]; do
  if [ -s "$W/failed" ]; then cat "$W/failed"; echo; exit 1; fi
  kill -0 $pid 2>/dev/null || { echo "the core stopped:"; tail -5 "$W/server.log"; exit 1; }
  i=$((i+1)); [ $i -lt 240 ] || { echo "the core did not start in two minutes:"; tail -5 "$W/server.log"; exit 1; }; sleep 0.5
done
REXX_PATH="$me:$REXX_PATH" rexx "$me/story/complaint.rex" "$W" "$me" "$CASES"
