#!/bin/sh
set -e
cd "$(dirname "$0")"
REXX="${REXX:-rexx}"
"$REXX" test_cpp.rex
