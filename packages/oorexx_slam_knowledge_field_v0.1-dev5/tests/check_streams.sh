#!/bin/sh
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT HUP INT TERM
rexx tests/reject.rex "$d"
rexx tests/stress.rex "$d" 100
rexx tests/stress.rex "$d" 10000
