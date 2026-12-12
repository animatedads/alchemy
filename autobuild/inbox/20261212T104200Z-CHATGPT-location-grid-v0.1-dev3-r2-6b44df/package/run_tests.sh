#!/bin/sh
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$(pwd)/src${REXX_PATH:+:$REXX_PATH}"
rexx tests/test_grid_service.rex
