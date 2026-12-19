#!/bin/sh
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$PWD/src"
"${REXX:-rexx}" tests/continuation.rex
