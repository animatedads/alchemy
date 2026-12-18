#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${TOPIC_FOLLOWER_ROOT:?Supply path to published Topic Follower dev3}"
export REXX_PATH="$PWD/src:$TOPIC_FOLLOWER_ROOT"
exec rexx tests/test_topic.rex "$TOPIC_FOLLOWER_ROOT"
