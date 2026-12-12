#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/code:$PWD/tests:${REXX_PATH:-}"
rexx tests/test_emphasis.rex
rexx tests/test_fold.rex tests/grid/words.txt
