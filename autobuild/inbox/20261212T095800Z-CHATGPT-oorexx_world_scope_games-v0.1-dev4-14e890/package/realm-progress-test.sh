#!/bin/sh
set -eu
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
rexx realm-progress-test.rex write "$tmp"
rexx realm-progress-test.rex read "$tmp"
