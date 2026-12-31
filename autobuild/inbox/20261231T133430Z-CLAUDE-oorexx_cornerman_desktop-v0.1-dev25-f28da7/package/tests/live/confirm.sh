#!/bin/sh
# The person on Cornerman's page /opinions: confirms the first one that waits. For tests only. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
# sh confirm.sh WORK PORT          prints the page's first words, and what the form answered
W="$1"; U="https://localhost:$2/opinions"; C="cm_session=$(cat "$W/session")"
P=$(curl --noproxy '*' -s --cacert "$W/tls.crt" -H "Cookie: $C" "$U")
Q=$(printf '%s' "$P" | grep -o 'name="quote" value="[^"]*"' | head -1 | sed 's/.*value="//; s/"//')
[ -z "$Q" ] && { echo "nothing waits"; exit 1; }
O="https://localhost:$2"      # a core before dev37 takes forms only from its public name
[ "$(curl --noproxy '*' -s -o /dev/null -w '%{http_code}' --cacert "$W/tls.crt" -H "Cookie: $C" -H "Origin: $O" -d quote=none "$U")" = 403 ] && O=https://cornerman.rasenfalcon.com
curl --noproxy '*' -s -o /dev/null -w "%{http_code} $Q\n" --cacert "$W/tls.crt" -H "Cookie: $C" -H "Origin: $O" -d "quote=$Q" "$U"
