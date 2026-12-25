#!/bin/sh
# test_page.sh - the page's local server, asked with curl.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 25 December 2026.
here=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); port=$((20000+$$%9000)); u=http://127.0.0.1:$port; bad=0; n=0
ck(){ n=$((n+1)); [ "$2" = "$3" ] || { bad=$((bad+1)); echo "FAIL $1: expected [$3] got [$2]"; }; }
start(){ sh "$here/run_page.sh" $port "$W/data" > "$W/out" 2>&1 & pid=$!; for i in $(seq 100); do grep -q "#" "$W/out" && break; sleep .1; done; key=$(sed -n 's/.*#//p' "$W/out" | head -1); }
call(){ t=$1; shift; curl -s -m 60 -H "X-Bench-Key: $key" --data-binary "$1" $u/call/$t; }
has(){ case "$1" in *"$2"*) echo yes;; *) echo "no: $(printf %s "$1" | cut -c1-200)";; esac; }
trap 'kill $pid 2>/dev/null; rm -rf "$W"' EXIT
start
ck "the page" "$(curl -s -o /dev/null -w '%{http_code}' $u/)" 200
ck "script and style" "$(curl -s -o /dev/null -w '%{http_code}' $u/bench.js)$(curl -s -o /dev/null -w '%{http_code}' $u/bench.css)" 200200
ck "no other file" "$(curl -s --path-as-is -o /dev/null -w '%{http_code}' $u/../README.md)" 404
ck "another host name" "$(curl -s -o /dev/null -w '%{http_code}' -H 'Host: evil.example' $u/)" 403
ck "no key, no answer" "$(curl -s -o /dev/null -w '%{http_code}' -d '{}' $u/call/engines)" 403
ck "a wrong key" "$(curl -s -o /dev/null -w '%{http_code}' -H 'X-Bench-Key: 00' -d '{}' $u/call/engines)" 403
ck "nothing runs from elsewhere" "$(has "$(curl -s -i $u/)" "default-src 'none'; script-src 'self'")" yes
ck "not JSON" "$(curl -s -o /dev/null -w '%{http_code}' -H "X-Bench-Key: $key" -d 'x{' $u/call/open)" 400
ck "C++ is there, with its caution" "$(has "$(call engines '{}')" '"engine":"cpp"')" yes
r=$(call open '{"engine":"asm-z80","source":" org 100h\n ld c,9\n ret\n"}'); ck "opened" "$(has "$r" '"session":"s1"')" yes
r=$(call run '{"session":"s1"}'); ck "ran" "$(has "$r" '"stopped":"RETURNED"')" yes
r=$(call state '{"session":"s1","step":1}'); ck "a register 09 stays 09, a step is a number" "$(has "$r" '"hex":"09"')$(has "$r" '"step":1,')" yesyes
r=$(call source '{"session":"s1"}'); ck "the program comes back" "$(has "$r" '"code":[" org 100h"," ld c,9"," ret"]')" yes
r=$(call state '{"session":"s9","step":1}'); ck "a refusal" "$(has "$r" '"ok":false,"error":{"code":"NOT_FOUND"')" yes
r=$(call open '{"engine":"c","source":"#include <stdio.h>\nint main(void){ putchar(255); putchar(34); putchar(233); return 0; }"}'); call run '{"session":"s2"}' > "$W/r"; at=$(sed 's/.*"step":\([0-9]*\).*/\1/' "$W/r")
r=$(call state "{\"session\":\"s2\",\"step\":$at}"); ck "bytes that are not UTF-8" "$(has "$r" '"output":"\\xFF\"\\xE9"')" yes
kill $pid; pkill -P $pid 2>/dev/null; sleep .5; port=$((port+1)); u=http://127.0.0.1:$port; old=$key; start
ck "a new key at every start" "$([ "$old" = "$key" ] && echo same || echo new)" new
ck "the sessions are kept" "$(has "$(call state '{"session":"s1","step":1}')" '"hex":"09"')" yes
echo "$((n-bad)) passed, $bad failed"; [ $bad = 0 ]
