#!/bin/sh
# The test person at Cornerman's real page on a test node: opens ADDRESS with their session and says Allow or not.
# person.sh ADDRESS NODEDIR allow|deny     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
set -f; W="$2"; C="curl --noproxy * -s --cacert $W/tls.crt -b cm_session=$(cat "$W/session")"
TX=$($C -g "$1" | sed -n 's/.*name="tx" value="\([^"]*\)".*/\1/p')
O=$(printf %s "$1" | cut -d/ -f1-3)      # a core before dev37 takes forms only from its public name
[ "$($C -o /dev/null -w "%{http_code}" -X POST -H "Origin: $O" --data-urlencode "tx=none" "$O/authorize")" = 403 ] && O=https://cornerman.rasenfalcon.com
L=$($C -i -X POST -H "Origin: $O" --data-urlencode "tx=$TX" --data-urlencode "decision=$3" "${1%%\?*}" | tr -d '\r' | sed -n 's/^[Ll]ocation: //p')
[ -n "$L" ] && curl --noproxy '*' -s -o /dev/null -g "$L"
