#!/bin/sh
# The test person at Cornerman's page /approvals of a test node: answers one thing that waits. For tests only.
# sh approve.sh NODE PORT PLUGIN ID yes|no       such as: sh approve.sh /home/claude/work/lab/node 18443 brand b1-c1 yes
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.
W="$1"; U="https://localhost:$2/approvals"; C="curl --noproxy localhost -s --cacert $W/tls.crt -b cm_session=$(cat "$W/session")"
D=$($C "$U" | grep -o "name=\"plugin\" value=\"$3\"><input type=\"hidden\" name=\"id\" value=\"$4\"><input type=\"hidden\" name=\"digest\" value=\"[0-9a-f]*" | head -1 | sed 's/.*value="//')
[ -n "$D" ] || { echo "NOTHING LIKE $3 $4 WAITS"; exit 1; }
$C -o /dev/null -w "%{http_code} $3 $4 $5\n" -H "Origin: https://localhost:$2" --data-urlencode "plugin=$3" --data-urlencode "id=$4" --data-urlencode "digest=$D" --data-urlencode "answer=$5" "$U"
