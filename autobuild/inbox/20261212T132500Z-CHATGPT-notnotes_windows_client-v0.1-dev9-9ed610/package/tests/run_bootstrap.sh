#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export NOTNOTES_DATA_ROOT="$tmp"
export REXX_PATH="$PWD/rexx"
rexx tests/test_bootstrap.rex
