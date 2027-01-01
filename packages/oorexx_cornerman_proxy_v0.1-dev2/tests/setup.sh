# . tests/setup.sh  from a test: makes a small network on this machine in $W: a web server, a proxy with a TCP and an
# XTP listener, and two exit proxies that leave by other addresses (london over XTP, newyork over TCP).
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
W=$(mktemp -d); readonly W; PIDS=; B=${TEST_PORT:-19080}; export W B
cleanup() { rc=$?; trap - EXIT; for p in $PIDS; do kill $p 2>/dev/null || true; done; i=0; for p in $PIDS; do while kill -0 $p 2>/dev/null; do i=$((i+1)); [ $i -lt 200 ] || { echo "FAIL a proxy did not stop"; kill -9 $PIDS 2>/dev/null; rc=1; break; }; sleep .1; done; done; rm -rf "$W" || true; exit $rc; }
trap cleanup EXIT
REXX="${REXX:-rexx}"; ln -s "$PROXY_HOME/rules/trackers.txt" "$W/trackers.txt"
openssl req -x509 -newkey rsa:2048 -keyout "$W/k" -out "$W/c" -days 2 -nodes -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
openssl req -x509 -newkey rsa:2048 -keyout "$W/k2" -out "$W/c2" -days 2 -nodes -subj /CN=stranger >/dev/null 2>&1   # vouches for nobody here
: > "$W/log"; python3 "$PROXY_HOME/tests/origin.py" $B "$W/log" $((B+1)) "$W/c" "$W/k" & PIDS="$PIDS $!"
export TOKEN=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n') WEB_TRANSPORT_CA_FILE="$W/c"
hash() { printf '%s:%s' "$1" "$TOKEN" | sha256sum | cut -d' ' -f1; }
export XTP_ROUTE_FILE="$W/routes.tsv"
for r in "PROXYA $((B+5))" "LONDON $((B+6))"; do set -- $r; "$XTP_HOME/bin/xtp-admin" route add $1 --layer 4 --carrier udp --to 127.0.0.1:$2 >/dev/null; done
( umask 077; for s in web.proxy:5 web.exit:6; do printf '%s 00000000000c0de%s encrypt aes256gcm %s\n' ${s%:*} ${s#*:} "$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"; done > "$W/xtp.keys" )
common="private 127.0.0.1:$B
private 127.0.0.1:$((B+1))
xtp-keys xtp.keys"
cat > "$W/a.rules" <<R
name proxy-a
tcp 127.0.0.1:$((B+2))
xtp PROXYA web.proxy
user tom $(hash tom)
user ann $(hash ann)
trackers trackers.txt
route london xtp LONDON web.exit exit $TOKEN
route newyork tcp 127.0.0.1:$((B+3)) exit $TOKEN
cache localhost text/x-never 0
key-wait 4
$common
R
cat > "$W/london.rules" <<R
name exit-london
xtp LONDON web.exit
exit-address 127.0.0.2
user exit $(hash exit)
$common
R
cat > "$W/newyork.rules" <<R
name exit-newyork
tcp 127.0.0.1:$((B+3))
exit-address 127.0.0.3
user exit $(hash exit)
$common
R
for n in london newyork a; do
  "$REXX" "$PROXY_HOME/bin/proxy.rex" "$W/$n.rules" "$W/$n.log" < /dev/null > "$W/$n.out" 2>&1 & PIDS="$PIDS $!"
done
for n in london newyork a; do
  i=0; until grep -q READY "$W/$n.out"; do i=$((i+1)); [ $i -lt 200 ] || { echo "FAIL $n did not start"; cat "$W/$n.out"; exit 1; }; sleep .1; done
done
