#!/bin/sh
# The test person at Cornerman's real page /approvals on a test node: prints what waits, and presses Yes or No with their own session.
# person_answers.sh NODEDIR PORT look|yes|no [START]     START: how the id of what is meant begins, such as K7_ ; else the first that waits.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 and 26 Dec 2026.
W="$1"; O="https://localhost:$2"; set -f
get() { curl --noproxy '*' -s --cacert "$W/tls.crt" -b "cm_session=$(cat "$W/session")" "$@"; }
P=$(get "$O/approvals"); echo "$P" | sed 's/<[^>]*>/ /g' | tr -s ' \n' ' '; echo
[ "$3" = look ] && exit 0
F=$(echo "$P" | tr '\n' ' ' | sed 's/<form/\n<form/g' | grep "name=\"id\" value=\"${4:-}" | head -1)
[ -n "$F" ] || { echo "NOTHING LIKE ${4:-that} WAITS"; exit 1; }
v() { echo "$F" | grep -o "name=\"$1\" value=\"[^\"]*\"" | head -1 | cut -d'"' -f4; }
get -X POST -H "Origin: $O" --data-urlencode "plugin=$(v plugin)" --data-urlencode "id=$(v id)" --data-urlencode "digest=$(v digest)" --data-urlencode "answer=$3" "$O/approvals" | sed 's/<[^>]*>/ /g' | tr -s ' \n' ' '
