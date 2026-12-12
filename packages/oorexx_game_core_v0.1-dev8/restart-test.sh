#!/bin/sh
set -eu
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
rexx restart-test.rex write "$root"
rexx restart-test.rex read "$root"
