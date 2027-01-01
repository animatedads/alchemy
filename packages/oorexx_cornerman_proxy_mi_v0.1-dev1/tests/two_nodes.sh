#!/bin/bash
# two_nodes.sh - the whole way of a request, on this machine in network namespaces: a PC, two nodes that have only XTP
# (raw IP protocol 36) between them, and on each node a proxy in the place of its MI, behind the MI's own wire (level 2).
# The nodes' xtpd and its ooRexx are those of the deployer's bundle. The same web address answers differently in the two
# places, as a site does that looks at where its visitor is. Needs root. Scratch keys only; changes nothing outside.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027.
#   BUNDLE=<unpacked rexxos-node-deploy> ALCHEMY_REPO_ROOT= XTP_HOME=<built oorexx_xtp> PROXY_HOME=<oorexx_cornerman_proxy> bash two_nodes.sh
set -u; here=$(cd "$(dirname "$0")/.." && pwd); : "${BUNDLE:?}" "${PROXY_HOME:?}" "${XTP_HOME:?}"
[ "$(id -u)" = 0 ] || { echo "SKIP needs root"; exit 77; }
. "$PROXY_HOME/env.sh"; REXX=${REXX:-rexx}; W=$(mktemp -d); readonly W; N=wp$$; PIDS=; bad=0; umask 077
cleanup() { for p in $PIDS; do kill "$p" 2>/dev/null; done; sleep 1; for p in $PIDS; do kill -9 "$p" 2>/dev/null; done; for n in pc m1 m2 i1 i2; do ip netns del "$N$n" 2>/dev/null; done; rm -rf "$W"; }
trap cleanup EXIT
ok() { if [ "$1" = 0 ]; then echo "PASS $2"; else echo "FAIL $2: ${3:-}" | head -c 600; echo; bad=1; fi; }
in_() { local n=$1; shift; ip netns exec "$N$n" "$@"; }
# in the background: $! is then the program itself, not a shell around it that would leave it behind
bg() { local n=$1; shift; ip netns exec "$N$n" "$@" & PIDS="$PIDS $!"; }
for n in pc m1 m2 i1 i2; do ip netns add "$N$n"; ip -n "$N$n" link set lo up; done
# a switch between PC and nodes: bridge in m1 would hide a fault, so each pair has its own wire
wire() { ip link add "$2" netns "$N$1" type veth peer name "$5" netns "$N$4"; ip -n "$N$1" addr add "$3" dev "$2"; ip -n "$N$1" link set "$2" up; ip -n "$N$4" addr add "$6" dev "$5"; ip -n "$N$4" link set "$5" up; }
wire pc a1 10.1.1.9/24 m1 e0 10.1.1.1/24; wire pc a2 10.1.2.9/24 m2 e0 10.1.2.1/24; wire m1 e1 10.1.3.1/24 m2 e1 10.1.3.2/24
mi() { ip link add "svc000$2" netns "$N$1" type veth peer name eth1 netns "$N$3"; ip -n "$N$1" link set "svc000$2" address "02:52:53:01:00:0$2"; ip -n "$N$1" addr add "10.209.$2.1/30" dev "svc000$2"; ip -n "$N$1" link set "svc000$2" up
  ip -n "$N$3" link set eth1 address "02:52:53:00:00:0$2"; ip -n "$N$3" addr add "10.209.$2.2/30" dev eth1; ip -n "$N$3" link set eth1 up; ip -n "$N$3" route add default via "10.209.$2.1"; }
mi m1 3 i1; mi m2 1 i2
# the web: one address, a server of its own in each place
for m in "m1 NewYork" "m2 Frankfurt"; do set -- $m; ip -n "$N$1" addr add 198.51.100.7/32 dev lo
  cat > "$W/$1.py" <<P
import http.server
class H(http.server.BaseHTTPRequestHandler):
    protocol_version="HTTP/1.1"
    def log_message(s,*a): open("$W/$1.web","a").write(s.path+"\n")
    def do_GET(s):
        b=(b"<title>Shop</title><p>Same for all.</p><p>Prices for $2.</p>" if not s.path.startswith("/big") else bytes(range(256))*12000)
        s.send_response(200); s.send_header("Content-Type","text/html" if not s.path.startswith("/big") else "application/octet-stream"); s.send_header("Content-Length",str(len(b))); s.send_header("Cache-Control","max-age=60"); s.end_headers(); s.wfile.write(b)
http.server.ThreadingHTTPServer(("198.51.100.7",80),H).serve_forever()
P
  bg "$1" python3 "$W/$1.py"; done
hex() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }; TOKEN=$(hex | head -c 32); h() { printf '%s:%s' "$1" "$TOKEN" | sha256sum | cut -d' ' -f1; }
# one key for each service: into the proxies of both nodes, and between an MI and its own node for the way out
K() { printf '%s\t%s\tencrypt\tchacha20poly1305\t%s\n' "$1" "$2" "$3"; }; kp=$(hex); k1=$(hex)
mkdir -p "$W/xk"; tar -xzf "$BUNDLE/xtpd/xtpd-field-kit.tar.gz" -C "$W/xk" --strip-components=1; X="$W/xk/bin/kit-rexx"; XP=$(ls -d "$W"/xk/pkg/oorexx_xtpd_v* | sort -V | tail -1)
node() { # NS WIRE-NUMBER MI-PEER LISTEN-ADDRESSES OTHER PEERS...
  local m=$1 w=$2; mkdir -p "$W/$m"; K web.proxy 00000000000000a1 "$kp" > "$W/$m/keys"; K web.exit 00000000000000a2 "$k1" >> "$W/$m/keys"
  { echo "web.proxy service encrypt exec $X $here/bin/web-hook.rex $W/$m/sock web.proxy mi-proxy"; [ "$m" = m1 ] && echo "web.exit service encrypt exec $X $here/bin/web-hook.rex $W/$m/sock web.proxy frankfurt1"; } > "$W/$m/services"
  { echo "mi-proxy 2 l2 02:52:53:00:00:0$w@svc000$w"; printf '%b' "$4"; } > "$W/$m/peers"
  { printf 'socket %s\nservices %s\npeers %s\nkeys %s\nroutes %s\nlog %s\n' "$W/$m/sock" "$W/$m/services" "$W/$m/peers" "$W/$m/keys" "$W/$m/routes" "$W/$m/log"; printf '%b' "$3"; [ "$m" = m1 ] && echo "listen 2 l2 svc0003 web.exit"; } > "$W/$m/conf"
  bg "$m" "$X" "$XP/bin/xtpd.rex" "$W/$m/conf" > "$W/$m/out" 2>&1; }
node m1 3 'listen 3 raw36 10.1.1.1\nlisten 3 raw36 10.1.3.1\n' 'pc 3 raw36 10.1.1.9\nfrankfurt1 3 raw36 10.1.3.2\n'
node m2 1 'listen 3 raw36 10.1.2.1\nlisten 3 raw36 10.1.3.2\n' 'pc 3 raw36 10.1.2.9\nnewyork1 3 raw36 10.1.3.1\n'
for m in m1 m2; do for _ in $(seq 150); do grep -q 'running:' "$W/$m/log" 2>/dev/null && break; sleep .1; done; grep -q 'running:' "$W/$m/log"; ok $? "xtpd on $m" "$(tail -3 "$W/$m/out")"; done
# the proxies: the rules that the service layer writes, and the owner's file
proxy() { # NS NODE IP OWNER-LINES
  mkdir -p "$W/$1/s"; K web.proxy 00000000000000a1 "$kp" > "$W/$1/s/xtp.keys"; [ "$1" = i1 ] && K web.exit 00000000000000a2 "$k1" >> "$W/$1/s/xtp.keys"
  printf 'user tom %s\nuser peer %s\nprivate 198.51.100.7:80\n%b' "$(h tom)" "$(h peer)" "$4" > "$W/$1/s/owner.rules"
  sed -n 's/^conf.line=//p' "$here/services/proxy.service" | sed "s#@NODE@#$2#;s#@IP@#$3#;s#@P@/oorexx_cornerman_proxy_v[^/]*#$PROXY_HOME#;s#/etc/proxy/secrets#$W/$1/s#" > "$W/$1/rules"
  in_ "$1" "$REXX" "$PROXY_HOME/bin/check.rex" "$W/$1/rules" > "$W/$1/check" 2>&1; ok $? "check in the place of $2's MI" "$(cat "$W/$1/check")"
  bg "$1" "$REXX" "$PROXY_HOME/bin/proxy.rex" "$W/$1/rules" "$W/$1/log" > "$W/$1/out" 2>&1; }
proxy i1 newyork1 10.209.3.2 "route frankfurt1 xtp mu web.exit peer $TOKEN\n"; proxy i2 frankfurt1 10.209.1.2 ""
# the PC: a proxy for its browsers, that knows the two others
mkdir -p "$W/pc"; K web.proxy 00000000000000a1 "$kp" > "$W/pc/keys"
printf 'name pc\ntcp 127.0.0.1:3128\nxtp-keys %s\nxtp-peer newyork1 3 raw36 10.1.1.1\nxtp-peer frankfurt1 3 raw36 10.1.2.1\nuser tom %s\nroute newyork1 xtp newyork1 web.proxy peer %s\nroute frankfurt1 xtp frankfurt1 web.proxy peer %s\nroute through xtp newyork1 web.proxy peer@frankfurt1 %s\n' "$W/pc/keys" "$(h tom)" "$TOKEN" "$TOKEN" "$TOKEN" > "$W/pc/rules"
bg pc "$REXX" "$PROXY_HOME/bin/proxy.rex" "$W/pc/rules" "$W/pc/log" > "$W/pc/out" 2>&1
for p in i1 i2 pc; do for _ in $(seq 100); do grep -q READY "$W/$p/out" 2>/dev/null && break; sleep .1; done; grep -q READY "$W/$p/out"; ok $? "proxy $p" "$(cat "$W/$p/out")"; done
get() { in_ pc curl -s -m 30 --noproxy '' -x http://127.0.0.1:3128 -U "$1:$TOKEN" "$2"; }; U=http://198.51.100.7
r=$(get tom@newyork1 $U/); [[ $r == *NewYork* ]]; ok $? "the PC sees New York's page: PC, XTP, xtpd, hook, level 2, proxy" "$r"
r=$(get tom@frankfurt1 $U/); [[ $r == *Frankfurt* ]]; ok $? "and Frankfurt's" "$r"
r=$(get tom@through $U/other); [[ $r == *Frankfurt* ]]; ok $? "Frankfurt by way of New York: MI, own wire, xtpd, XTP, xtpd, MI" "$r"
r=$(get tom "http://proxy.cornerman/compare?as=text&a=newyork1&b=frankfurt1&url=http%3A%2F%2F198.51.100.7%2Fab"); [[ $r == *"- Prices for NewYork."*"+ Prices for Frankfurt."* ]]; ok $? "A-B on the PC" "$r"
get tom+a@newyork1 $U/once >/dev/null; get tom+b@newyork1 $U/once > /dev/null; [ "$(grep -c '^/once$' "$W/m1.web")" = 1 ]; ok $? "two sessions, one retrieval in New York"
get tom@through $U/big > "$W/big"; python3 -c "open('$W/real','wb').write(bytes(range(256))*12000)"; cmp -s "$W/real" "$W/big"; ok $? "3 MB by the longest way, byte for byte" "$(stat -c %s "$W/big")"
for i in 1 2 3 4 5 6 7 8; do get tom@through "$U/big?$i" > "$W/big$i" & J="${J:-} $!"; done; wait $J; c=0; for i in 1 2 3 4 5 6 7 8; do cmp -s "$W/real" "$W/big$i" && c=$((c+1)); done; [ $c = 8 ]; ok $? "eight at once" "$c"
[ -z "$(for n in m1 m2 i1 i2; do in_ $n ss -Hltn | grep -v '198.51.100.7:80'; done)" ]; ok $? "no TCP port is open on a node or an MI, but for the test's web server"
grep -q 'accepted: web.proxy from pc .*encrypt' "$W/m1/log"; ok $? "encrypted at the node" "$(tail -3 "$W/m1/log")"
in_ pc sh -c "sed 's/$kp/$(hex)/' $W/pc/keys > $W/pc/wrong"; sed "s#^xtp-keys .*#xtp-keys $W/pc/wrong#;s/:3128/:3129/;s/^name pc/name pc2/" "$W/pc/rules" > "$W/pc/rules2"
bg pc "$REXX" "$PROXY_HOME/bin/proxy.rex" "$W/pc/rules2" "$W/pc/log2" > "$W/pc/out2" 2>&1; sleep 2
r=$(in_ pc curl -s -m 40 --noproxy '' -o /dev/null -w '%{http_code}' -x http://127.0.0.1:3129 -U "tom@newyork1:$TOKEN" $U/); [ "$r" = 502 ]; ok $? "the wrong XTP key gets nowhere" "$r"
[ $bad = 0 ] && echo "PASS two_nodes" || { echo "FAIL two_nodes"; for f in m1/log m2/log i1/log i2/log pc/log; do echo "== $f"; tail -6 "$W/$f"; done; }
exit $bad
