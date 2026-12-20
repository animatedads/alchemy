#!/bin/sh
set -eu
directory=$(mktemp -d)
trap 'rm -rf "$directory"' EXIT HUP INT TERM
export WIRE_TEST_DIR="$directory"
rexx tests/test_wire_application.rex
node tests/browser-renderer.mjs
