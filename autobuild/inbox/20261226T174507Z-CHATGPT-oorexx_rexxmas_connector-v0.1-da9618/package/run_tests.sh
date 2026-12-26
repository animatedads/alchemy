#!/bin/sh
set -eu
export REXX_PATH="$PWD/src"
a=$(mktemp); b=$(mktemp)
trap 'rm -f "$a" "$b"' EXIT
rexx test_connector.rex > "$a"
cat "$a"
test "$(grep -c '^PASS ' "$a")" = 42
rexx test_connector.rex > "$b"
cmp "$a" "$b"
echo "PASS independent process cold evidence identity"
