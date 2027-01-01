# sh run_proxy.sh WORK   the plugin with the estate's proxy (oorexx_cornerman_proxy, from ALCHEMY_REPO_ROOT, unchanged).
# Over TCP always; over XTP too when XTP_HOME names a built oorexx_xtp. Architecture: Tom Dyer. Code: Claude (Opus 5.6).
set -eu
W=$1; mkdir "$W"; chmod 711 "$W"; me=$(cd "$(dirname "$0")/.." && pwd); REXX="${REXX:-rexx}"; A=$ALCHEMY_REPO_ROOT
X=$(ls -d "$A"/packages/oorexx_cornerman_proxy_v* | sort -V | tail -1)
P=${PROXY_TEST_PORT:-18850}; Q=$((P+1)); PIDS=
trap 'for p in $PIDS; do kill $p 2>/dev/null || true; done' EXIT
: > "$W/log"; python3 "$(ls -d "$me"/../oorexx_web_transport_v*/tests/site.py | tail -1)" $P "$W/log" >/dev/null 2>&1 & PIDS="$PIDS $!"
openssl req -x509 -newkey rsa:2048 -keyout "$W/k" -out "$W/c" -days 2 -nodes -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
chmod 644 "$W/c"; export WEB_TRANSPORT_CA_FILE="$W/c"; : > "$W/log2"
python3 "$X/tests/origin.py" $((P+3)) "$W/log2" $((P+4)) "$W/c" "$W/k" >/dev/null 2>&1 & PIDS="$PIDS $!"
T=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
{ echo "name test"; echo "tcp 127.0.0.1:$Q"; echo "user tom $(printf 'tom:%s' $T | sha256sum | cut -d' ' -f1)"; echo "private 127.0.0.1:$P"; echo "private 127.0.0.1:$((P+4))"; } > "$W/p.rules"
if [ -n "${XTP_HOME:-}" ]; then
  export XTP_ROUTE_FILE="$W/routes.tsv"; "$XTP_HOME/bin/xtp-admin" route add PROXYA --layer 4 --carrier udp --to 127.0.0.1:$((P+2)) >/dev/null; chmod 644 "$XTP_ROUTE_FILE"
  ( umask 077; echo "web.proxy 00000000000c0de5 encrypt aes256gcm $(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')" > "$W/xtp.keys" )
  { echo "xtp PROXYA web.proxy"; echo "xtp-keys xtp.keys"; } >> "$W/p.rules"
fi
# the proxy has its own paths, as its env.sh says
( PROXY_HOME=$X; export PROXY_HOME; unset REXX_PATH; . "$X/env.sh"; exec "$REXX" "$X/bin/proxy.rex" "$W/p.rules" ) > "$W/p.out" 2>&1 & PIDS="$PIDS $!"
i=0; until python3 -c "import socket;socket.create_connection(('127.0.0.1',$Q),1)" 2>/dev/null; do i=$((i+1)); [ $i -lt 100 ] || { cat "$W/p.out"; echo "FAIL the proxy did not start"; exit 1; }; sleep .1; done
export REXX_PATH="$REXX_PATH:$X/src${XTP_HOME:+:$XTP_HOME/rexx}" LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}${XTP_HOME:+:$XTP_HOME/lib}"
one() { mkdir "$W/$1$2"; chmod 755 "$W/$1$2"; : > "$W/log"; [ ! -f "$W/xtp.keys" ] || cp -p "$W/xtp.keys" "$W/$1$2/"; "$REXX" "$me/tests/test_proxy.rex" "$W/$1$2" $P "$W/log" $Q $T $1 $2; }
U=-; [ "$(id -u)" != 0 ] || [ "${TEST_USERS:-yes}" != yes ] || U=620000
one tcp $U
( . "$me/tests/umi_env.sh"; one tcp umi )
if [ -n "${XTP_HOME:-}" ]; then one xtp $U; else echo "SKIP test_proxy over XTP: XTP_HOME names no built oorexx_xtp"; fi
