#!/bin/sh
set -eu
a=$(mktemp); b=$(mktemp)
trap 'rm -f "$a" "$b"' EXIT
rexx semantic_replay_test.rex > "$a"
rexx semantic_replay_test.rex > "$b"
cmp "$a" "$b"
cat "$a"
echo "PASS independent semantic replay processes match"
