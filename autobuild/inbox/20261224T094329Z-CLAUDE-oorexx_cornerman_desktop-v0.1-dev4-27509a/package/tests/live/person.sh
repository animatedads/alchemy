#!/bin/sh
# The test person at Cornerman's real page on a test node: opens ADDRESS with their session and says Allow or not.
# person.sh ADDRESS NODEDIR allow|deny     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
set -f; W="$2"; C="curl --noproxy * -s --cacert $W/tls.crt -b cm_session=$(cat "$W/session")"
TX=$($C -g "$1" | sed -n 's/.*name="tx" value="\([^"]*\)".*/\1/p')
L=$($C -i -X POST -H "Origin: https://cornerman.rasenfalcon.com" --data-urlencode "tx=$TX" --data-urlencode "decision=$3" "${1%%\?*}" | tr -d '\r' | sed -n 's/^[Ll]ocation: //p')
[ -n "$L" ] && curl --noproxy '*' -s -o /dev/null -g "$L"
