#!/bin/sh
# v094_sqlite_index_path.sh <seeds> - random SQLite files, searched by an index and by a scan.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
here=$(cd "$(dirname "$0")" && pwd)
for seed in $1; do
  w=$(mktemp -d)
  python3 "$here/v094_make_index_db.py" $seed "$w/a.sqlite" "$w/where.txt" || exit 1
  rexx "$here/v094_sqlite_index_path.rex" "$w/a.sqlite" "$w/where.txt" || exit 1
done
