#!/bin/sh
# Tom Dyer's test, 31 Dec 2026: a Chromium and the Cornerman browser pull the same page through our network, with one
# retrieval. Chromium comes over TCP, the Cornerman browser over protected XTP. Code: Claude (Opus 5.6).
set -eu
cd "$(dirname "$0")/.."; . ./env.sh; . tests/setup.sh
n() { grep -c "GET $1 " "$W/log" || true; }
bad=0; is() { if [ "$2" = "$3" ]; then echo "  ok   $1"; else echo "  FAIL $1: $2, not $3"; bad=1; fi; }
echo "Chromium first, then Cornerman"
python3 tests/chromium.py http://127.0.0.1:$B/article > "$W/c1"; cat "$W/c1"
"$REXX" tests/cornerman.rex http://127.0.0.1:$B/article > "$W/r1"; cat "$W/r1"
is "the server was asked for /article" "$(n /article)" 1
is "Chromium shows the page" "$(grep -c 'ate the café ledger' "$W/c1")" 1
is "Cornerman shows the page" "$(grep -c 'ate the café ledger' "$W/r1")" 1
is "Cornerman's came from the cache" "$(grep -c 'proxy: HIT' "$W/r1")" 1
echo "Cornerman first, then Chromium"
"$REXX" tests/cornerman.rex http://127.0.0.1:$B/two > /dev/null; python3 tests/chromium.py http://127.0.0.1:$B/two > "$W/c2"
is "the server was asked for /two" "$(n /two)" 1; is "Chromium shows it" "$(grep -c 'about lighthouses' "$W/c2")" 1
echo "both at the same moment (the server takes 0.4 s)"
"$REXX" tests/cornerman.rex "http://127.0.0.1:$B/article?again=1" > "$W/r3" & r=$!
"$REXX" tests/cornerman.rex "http://127.0.0.1:$B/article?again=1" > "$W/r4" & q=$!
python3 tests/chromium.py "http://127.0.0.1:$B/article?again=1" > "$W/c3"; wait $r $q
is "the server was asked for /article?again=1" "$(n '/article?again=1')" 1
is "all three show it" "$(cat "$W/r3" "$W/r4" "$W/c3" | grep -c 'ate the café ledger')" 3
is "no tracker was asked, and none is left in Chromium's page" "$(grep -c 'trackers left: 0' "$W/c1")" 1
is "no picture was fetched before a browser asked" "$(grep 'chart.png' "$W/log" | grep -c prefetch || true)" 0
[ $bad = 0 ] && echo "PASS test_same_page" || { echo "FAIL test_same_page"; tail -20 "$W/a.log"; exit 1; }
