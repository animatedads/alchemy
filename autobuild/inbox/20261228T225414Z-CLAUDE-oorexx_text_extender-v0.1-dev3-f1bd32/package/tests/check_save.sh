#!/bin/sh
# check_save.sh - the index on disk, then the same file read by another process.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
pkg=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d)
rexx "$pkg/tests/check_save.rex" "$w" || exit 1
rexx "$pkg/tests/check_reload.rex" "$w/notes.tx" || exit 1
