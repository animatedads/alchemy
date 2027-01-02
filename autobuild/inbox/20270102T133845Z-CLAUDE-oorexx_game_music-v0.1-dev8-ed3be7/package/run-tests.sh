#!/bin/sh
# The tests that need no loudspeaker.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
set -eu
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
G="$ALCHEMY_REPO_ROOT/packages/oorexx_game_mobile_v0.1-dev8"
F="$ALCHEMY_REPO_ROOT/packages/oorexx_foreign_runtime_v0.22.6"
REXX_PATH="$PWD/src:$PWD/tests:$F/rexx"; export REXX_PATH
LD_LIBRARY_PATH="$F/build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export LD_LIBRARY_PATH
rexx tests/kerneltest.rex NEED
rexx tests/theorytest.rex
rexx tests/instrumenttest.rex
rexx tests/desktest.rex
rexx tests/singertest.rex
rexx tests/banktest.rex
rexx tests/sketchtest.rex
rexx tests/musictest.rex
MUSIC_KERNEL=REXX REXX_PATH="$PWD/src:$PWD/tests" rexx tests/musictest.rex
REXX_PATH="$PWD/src:$PWD/tests:$F/rexx:$PWD/examples:$G/src:$G/examples:$ALCHEMY_REPO_ROOT/packages/oorexx_game_core_v0.1-dev8" rexx tests/starfalltest.rex
