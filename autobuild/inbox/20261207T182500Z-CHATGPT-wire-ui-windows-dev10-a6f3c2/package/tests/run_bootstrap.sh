#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export REXX_PATH="$PWD/rexx"
rexx tests/test_bootstrap.rex
