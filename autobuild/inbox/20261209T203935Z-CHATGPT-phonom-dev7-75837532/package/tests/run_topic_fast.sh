#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${TOPIC_FOLLOWER_ROOT:?Supply path to published Topic Follower dev3}"
export REXX_PATH="$PWD/src:$TOPIC_FOLLOWER_ROOT"
rexx tests/test_topic_fast.rex "$TOPIC_FOLLOWER_ROOT"
rexx tests/topic_heldout.rex "$TOPIC_FOLLOWER_ROOT"
rexx tests/test_topic_lock.rex "$TOPIC_FOLLOWER_ROOT"
exec rexx tests/topic_domain.rex "$TOPIC_FOLLOWER_ROOT"
