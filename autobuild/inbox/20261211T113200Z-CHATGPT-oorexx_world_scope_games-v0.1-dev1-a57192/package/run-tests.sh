#!/bin/sh
set -eu
: "${ALCHEMY_REPO_ROOT:?Set ALCHEMY_REPO_ROOT to the estate clone}"
core="$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev5"
test -f "$core/GameCore.cls"
# The exact upstream core remains external; do not silently use another implementation.
export PATH="$core:$PATH"
export REXX_PATH="$core${REXX_PATH:+:$REXX_PATH}"
rexx kingdom-test.rex
rexx realm-content-test.rex
