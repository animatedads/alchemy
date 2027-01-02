#!/bin/sh
# run_autobuild_smokes.sh - the smoke tests listed in tests/autobuild_smokes.txt, on a copy, each in a new database folder.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), v0.94-dev1. The list: every smoke that passes on v0.92-dev1 with no
# native SQLite writer and no Instrumentation Mesh; v0.94-dev1 passes the same ones, compared line for line.
here=$(cd "$(dirname "$0")/.." && pwd); w=$(mktemp -d); cp -R "$here/." "$w/p"; cd "$w/p/tests" || exit 1
REXX_PATH="$w/p/src:$w/p/tests:$REXX_PATH"; export REXX_PATH
fails=0; n=0
while read -r t; do
  n=$((n+1)); mkdir "$w/db$n"
  if timeout 200 rexx "$t" "$w/db$n" < /dev/null > "$w/out" 2>&1; then echo "PASS $t"
  else fails=$((fails+1)); echo "FAIL $t"; tail -5 "$w/out"; fi
done < autobuild_smokes.txt
rm -rf "$w"
echo "$n smokes, $fails failed"; [ $fails -eq 0 ] && [ $n -ge 60 ]
