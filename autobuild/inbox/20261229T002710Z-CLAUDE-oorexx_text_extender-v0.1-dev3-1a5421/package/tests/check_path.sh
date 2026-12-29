#!/bin/sh
# check_path.sh - the index path against a scan, on SQLite. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
pkg=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d)
for seed in 1 2; do rexx "$pkg/tests/check_path.rex" "$w" 40 $seed || exit 1; done
