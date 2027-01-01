#!/bin/sh
# The tests that need no loudspeaker.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
G="$ALCHEMY_REPO_ROOT/packages/oorexx_game_mobile_v0.1-dev7"
REXX_PATH="$PWD/src:$PWD/tests"; export REXX_PATH
rexx tests/theorytest.rex
rexx tests/instrumenttest.rex
rexx tests/musictest.rex
REXX_PATH="$PWD/src:$PWD/tests:$PWD/examples:$G/src:$G/examples:$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev8" rexx tests/starfalltest.rex
