#!/bin/sh
# test_try.sh -- TR01 and TR02 of tests/expected.txt: a session at the prompt of bin/try.sh, and the pasted code run
# as it is in a second shell. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
rules=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); W="$T/w"; mkfifo "$T/in"
TRY_PROVIDER=https://localhost:9/v1 sh "$rules/bin/try.sh" "$W" < "$T/in" > "$T/out" 2>&1 & pid=$!
exec 3> "$T/in"; fail=0
say() { printf '%s\n' "$1" >&3; }
await() { i=0; until grep -q -- "$1" "$T/out"; do i=$((i+1)); [ $i -lt 600 ] || { echo "FAIL waited for: $1"; cat "$T/out"; exec 3>&-; exit 1; }; sleep 0.2; done; }
is() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: $2"; fail=1; fi; }
await "To run pasted code"
say 'ask {"age":44,"place":"UK"}'; await "DECIDED: permitted = yes"; say 'ask {"age":44,"place":"FR"}'; await "^rules> GAP"
say holes; await "your choice"; say 2; say "UK licence only"; say q; await "release 2 is in dev"; say publish; await "prod has release 2"
say 'ask {"age":45,"place":"FR"}'; await "DECIDED: permitted = no"
say 'rule bad if colour = "red" then permitted -> no'; await "Nothing was released"; say 'drop bad'; await "release 3 is in dev"
say 'rule teen if age < 21 and place = "UK" then permitted -> no'; await "problem:.*teen"; say publish; await "holes walks you"
say 'keep adult in the UK {"age":30,"place":"UK"} yes'; await 'kept. "adult in the UK" holds'; say 'drop teen'; await "release 5 is in dev"; say 'rule adult if age >= 18 and place != "FR" then permitted -> no'; await "broken case: .adult in the UK"
say publish; await "1 of 1 kept cases\|the kept case is broken"; say cases; await "1 kept, 1 broken"; say 'forget adult in the UK'; await "taken away"
say 'message Where is my parcel?!'; await "open: Is the writer angry"; say 'key xai'; say 'xai-TRYTEST-NOT-REAL-0001'; await "stored in this scratch node"
say 'message Where is it now?!'; i=0; until [ "$(grep -c 'open: Is the writer angry' "$T/out")" -ge 2 ]; do i=$((i+1)); [ $i -lt 400 ] || { echo "FAIL no second answer"; break; }; sleep 0.2; done
is "TR03 with a key the question goes out" "$(grep 'open: Is the writer angry' "$T/out" | tail -1 | grep -c -e 'provider of the LLM' -e 'no answer came back' -e 'in time')" "1"
is "TR03 the key is in no file and no log" "$(grep -rl 'TRYTEST' "$W" "$T/out" | wc -l | tr -d ' ')" "0"
say 'code python'; await "ask.py"; say 'code curl'; await "sh ask.sh"; say 'old python'; await "compare_old.py"; sleep 1
is "EX04 the program for old code, from the prompt" "$(cd "$W/paste"; sed 's/^    raise NotImpl.*/    return "maybe"/' compare_old.py > o.py; python3 o.py > o.txt 2>&1; echo "$? $(grep -c '^DIFFERENT' o.txt | sed 's/^[1-9][0-9]*$/some/')")" "1 some"
is "TR01 pasted Python stops at no" "$( . "$W/env.sh"; cd "$W/paste"; sed 's/^    \.\.\.$/    print("YES")/' ask.py > a.py; python3 a.py 2>&1; echo "end $?")" "end 0"
is "TR01 pasted Python goes on at yes" "$( . "$W/env.sh"; cd "$W/paste"; sed 's/^    \.\.\.$/    print("YES")/; s/age=0/age=44/' ask.py > a.py; python3 a.py 2>&1)" "YES"
is "TR01 pasted curl" "$( . "$W/env.sh"; cd "$W/paste"; sh ask.sh 2>&1 | grep -c '"status":"DECIDED"')" "1"
port=$(cat "$W/port"); is "TR02 this computer only" "$(grep -c "address=127.0.0.1 port=$port" "$W/server.log")" "1"
say quit; exec 3>&-; wait $pid; is "TR02 stops" "$(grep -c '^stopped' "$T/out")" "1"
is "TR02 no key is left" "$(grep -rl -e cmk_ -e cm_session -e 'PRIVATE KEY' "$W" | wc -l | tr -d ' ')$(ls "$W" | grep -c -e key -e token -e cookie -e '^tc$')" "00"
grep -q "NIL object" "$T/out" && { echo "FAIL the prompt says NIL object"; fail=1; }
[ $fail -eq 0 ] && rm -rf "$T"; echo "test_try: $fail FAIL"; exit $fail
