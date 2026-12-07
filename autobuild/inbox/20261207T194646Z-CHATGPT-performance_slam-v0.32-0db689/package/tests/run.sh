#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/code:${REXX_PATH:-}"
rexx tests/test_conversation.rex
rexx tests/test_turns.rex
rexx tests/test_blinks.rex
