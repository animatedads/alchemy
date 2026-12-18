#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/code:${REXX_PATH:-}"
TOPIC_FOLLOWER_ROOT=${TOPIC_FOLLOWER_ROOT:-}
if [ -z "$TOPIC_FOLLOWER_ROOT" ] && [ -n "${ALCHEMY_REPO_ROOT:-}" ]; then
  TOPIC_FOLLOWER_ROOT="$ALCHEMY_REPO_ROOT/packages/oorexx_slam_topic_follower_v0.1-dev3"
fi
if [ ! -f "$TOPIC_FOLLOWER_ROOT/TopicFollower.cls" ]; then
  echo "FAIL: set TOPIC_FOLLOWER_ROOT to the accepted Topic Follower v0.1-dev3 package" >&2
  exit 2
fi
export REXX_PATH="$PWD/tests/emulator:$TOPIC_FOLLOWER_ROOT:$REXX_PATH"
rexx tests/test_conversation.rex
rexx tests/test_turns.rex
rexx tests/test_blinks.rex
rexx tests/test_concept_emphasis.rex
rexx tests/test_grid_job.rex
