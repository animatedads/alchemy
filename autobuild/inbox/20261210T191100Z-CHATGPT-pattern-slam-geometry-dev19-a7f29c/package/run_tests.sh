#!/bin/sh
set -eu
base=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT HUP INT TERM
cp "$base/shape-stream.rex" "$base/test.rex" "$d/"
cd "$d"
rexx test.rex
