#!/usr/bin/env bash
# run.sh PORT [ROUNDS] - MySQL's own answers against ours, then the hard cases. REXX_PATH as in run_tests.sh.
here=$(cd "$(dirname "$0")" && pwd); port=$1; t=$(mktemp -d)
rexx "$here/../../mysql_wire_server.rex" "$t/home" "$port" 127.0.0.1 >"$t/log" 2>&1 & p=$!
for _ in $(seq 100); do grep -q 'listener on' "$t/log" && break; sleep 0.1; done
python3 "$here/replay.py" check "$port" "$here/mysql_8_0_46.jsonl"; a=$?
kill $p 2>/dev/null; wait $p 2>/dev/null
if grep -a 'msqlshim fault\|client failure' "$t/log"; then a=1; fi
python3 "$here/hard.py" "$((port + 1))" "${2:-15}"; b=$?
rm -rf "$t"; [ $a = 0 ] && [ $b = 0 ] && echo 'MSQLSHIM AGAINST MYSQL PASS'
