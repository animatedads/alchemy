#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/src"
python3 tools/verify_model.py
rexx tests/test_and_benchmark.rex
exec rexx tests/test_gb.rex
