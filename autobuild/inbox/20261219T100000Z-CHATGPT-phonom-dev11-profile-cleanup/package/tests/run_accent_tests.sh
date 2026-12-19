#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/src"
rexx tests/test_accent.rex tests/accent-fixtures
(ulimit -n 64; rexx tests/test_profile_cleanup.rex "$PWD/tests/profile-fixtures/invalid")
