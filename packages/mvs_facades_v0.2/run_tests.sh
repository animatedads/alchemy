#!/bin/sh
cd "$(dirname "$0")" || exit 1
REXX_PATH="$PWD/src${REXX_PATH:+:$REXX_PATH}" exec rexx tests/run_tests.rex
