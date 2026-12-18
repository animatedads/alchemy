#!/bin/sh
set -eu
PKG="$(cd "$(dirname "$0")/.." && pwd)"
ROOT=${ALCHEMY_REPO_ROOT:-${REPO_ROOT:-}}
TOPIC_FOLLOWER_ROOT=${TOPIC_FOLLOWER_ROOT:-}
if [ -z "$TOPIC_FOLLOWER_ROOT" ] && [ -n "$ROOT" ]; then
  TOPIC_FOLLOWER_ROOT="$ROOT/packages/oorexx_slam_topic_follower_v0.1-dev3"
fi
GRID_PACKAGE=${GRID_EMULATOR_ROOT:-}
if [ -z "$GRID_PACKAGE" ] && [ -n "$ROOT" ]; then
  GRID_PACKAGE="$ROOT/packages/rexxos_grid_emulator_v0.1-dev17"
fi
[ -x "$GRID_PACKAGE/bin/grid-emulator" ] || { echo "FAIL: accepted rexxos_grid_emulator v0.1-dev17 required" >&2; exit 2; }
[ -f "$TOPIC_FOLLOWER_ROOT/TopicFollower.cls" ] || { echo "FAIL: accepted Topic Follower v0.1-dev3 required" >&2; exit 2; }
export REXX_PATH="$PKG/code:$TOPIC_FOLLOWER_ROOT${REXX_PATH:+:$REXX_PATH}"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/performance-slam-grid.XXXXXX")
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
export GRID_CLOCK=VIRTUAL GRID_SEED=3301 GRID_WORK="$WORK" GRID_EVENTS="$WORK/events.log"
set +e
"$GRID_PACKAGE/bin/grid-emulator" "$PKG/tests/emulator/concept_emphasis.scn" --quiet >"$WORK/out.txt" 2>&1
status=$?
set -e
cat "$WORK/out.txt"
[ "$status" -eq 0 ] || { echo "FAIL: estate emulator exit $status" >&2; exit 1; }
grep -q '^GRID SCENARIO PASS$' "$WORK/out.txt" || { echo "FAIL: scenario did not report PASS" >&2; exit 1; }
grep -q 'concept-cue' "$WORK/out.txt" || { echo "FAIL: MI did not return the concept cue" >&2; exit 1; }
echo "PASS: semantic emphasis job ran inside GridEmulator v0.1-dev17"
