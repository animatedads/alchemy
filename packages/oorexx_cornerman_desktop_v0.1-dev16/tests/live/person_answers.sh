#!/bin/sh
# The test person at Cornerman's real page /approvals on a test node: prints what waits, and presses Yes or No with their own session.
# person_answers.sh NODEDIR PORT look|yes|no     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026.
W="$1"; O="https://localhost:$2"; C="curl --noproxy * -s --cacert $W/tls.crt -b cm_session=$(cat "$W/session")"
P=$(set -f; $C "$O/approvals"); echo "$P" | sed 's/<[^>]*>/ /g' | tr -s ' \n' ' '; echo
[ "$3" = look ] && exit 0
v() { echo "$P" | grep -o "name=\"$1\" value=\"[^\"]*\"" | head -1 | cut -d'"' -f4; }
set -f; $C -X POST -H "Origin: $O" --data-urlencode "plugin=$(v plugin)" --data-urlencode "id=$(v id)" --data-urlencode "digest=$(v digest)" --data-urlencode "answer=$3" "$O/approvals" | sed 's/<[^>]*>/ /g' | tr -s ' \n' ' '
