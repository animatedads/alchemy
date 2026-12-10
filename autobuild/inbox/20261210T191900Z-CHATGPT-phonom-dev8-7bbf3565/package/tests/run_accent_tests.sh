#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/src"
exec rexx tests/test_accent.rex tests/accent-fixtures
