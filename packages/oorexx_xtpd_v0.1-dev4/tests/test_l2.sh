#!/usr/bin/env bash
# test_l2.sh -- dev4: a machine's own wire (an MI's service NIC) as an XTP level 2 carrier: two network namespaces and one veth pair.  Needs root.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 26 December 2026.
set -u
[[ $(id -u) = 0 ]] && command -v ip >/dev/null && ip netns add xl2probe$$ 2>/dev/null || { echo "SKIP level 2: needs root and network namespaces"; exit 77; }
ip netns del xl2probe$$; ROOT="$(cd "$(dirname "$0")/.." && pwd)"; W=$(mktemp -d); U=xl2u$$; I=xl2i$$; bad=0; D=
trap 'kill -9 $D 2>/dev/null; ip netns del $U 2>/dev/null; ip netns del $I 2>/dev/null; rm -rf -- "${W:?}"' EXIT
ok() { echo "PASS $*"; }; no() { echo "FAIL $*"; bad=1; }
key() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }; umask 077
ip netns add $U; ip netns add $I; ip -n $U link set lo up
printf 'run.mi\t00000000000000a1\tencrypt\tchacha20poly1305\t%s\nother.x\t00000000000000a2\tencrypt\tchacha20poly1305\t%s\n' "$(key)" "$(key)" > $W/keys
printf 'run.mi management encrypt exec /bin/cat\nother.x management encrypt exec /bin/cat\n' > $W/services
printf 'mi 2 l2 02:52:53:00:00:03@svc0003\nlo 4 udp 127.0.0.1:9\n' > $W/peers
printf 'socket %s\nservices %s\npeers %s\nkeys %s\nroutes %s\nlog %s\nlisten 4 udp 127.0.0.1:47111\nlisten 2 l2 svc0003 run.mi\n' $W/sock $W/services $W/peers $W/keys $W/routes $W/log > $W/conf
ip netns exec $U "$REXX_BIN" "$ROOT/bin/xtpd.rex" $W/conf > $W/out 2>&1 & D=$!
for i in $(seq 100); do grep -q "running:" $W/log 2>/dev/null && break; sleep .1; done
grep -q "running:" $W/log && grep -q "waiting for svc0003" $W/log && ok "the MI's wire is not there yet: the daemon runs without it and says so" || { no "start without the wire"; cat $W/out; }
ip link add svc0003 netns $U type veth peer name eth1 netns $I; ip -n $U link set svc0003 address 02:52:53:01:00:03 up; ip -n $I link set eth1 address 02:52:53:00:00:03 up
for i in $(seq 100); do grep -q "listening on xtpd.listen.2 svc0003 for run.mi" $W/log && break; sleep .1; done
grep -q "listening on xtpd.listen.2 svc0003 for run.mi" $W/log && ok "the wire comes: level 2 listens on it, for the one service" || no "the wire is not taken up"
H=$'#peer\tlayer\tcarrier\tdestination\tinterface\tmetric\tenabled\twire_filters\tmulticast'
printf '%s\nmu\t2\tl2\t02:52:53:01:00:03\teth1\t100\t1\t\t0\n' "$H" > $W/mi.tsv; printf '%s\nmu\t4\tudp\t127.0.0.1:47111\t\t100\t1\t\t0\n' "$H" > $W/lo.tsv
cat > $W/c.rex <<'X'
parse arg keys service size
k = .XtpServiceKeys~new(.array~of(.XtpFileKeySource~new(keys))); r = k~refresh; k~require(service, 'encrypt')
signal on syntax
s = .XtpSession~open('mu', service, 2500); d = copies('x', size); s~start('write', d); g = 0
do while g < size; x = s~read(65536, 8000); if s~lastFlag == 'TIMEOUT' | s~lastFlag == 'END' then leave; g = g + x~length; end
s~shutdown; ignore = s~close(4000); say 'GOT' g; exit
syntax: say 'NO' condition('O')~message; exit
::requires 'XtpSession.cls'
::requires 'XtpServiceKeys.cls'
X
mi() { XTP_ROUTE_FILE=$W/mi.tsv ip netns exec $I "$REXX_BIN" $W/c.rex "$@"; }
r=$(mi $W/keys run.mi 3000000); [[ $r = "GOT 3000000" ]] && grep -q "accepted: run.mi from mi .*encrypt" $W/log && ok "3 MB there and back over level 2, encrypted" || no "level 2: $r"
r=$(mi $W/keys other.x 10); [[ $r = NO*NOT_ADMITTED* ]] && ok "another service of the node is not to be had on that wire: ${r#*: }" || no "another service: $r"
r=$(XTP_ROUTE_FILE=$W/lo.tsv ip netns exec $U "$REXX_BIN" $W/c.rex $W/keys run.mi 10); [[ $r = NO*NOT_ADMITTED* ]] && ok "and the MI's service not on another carrier" || no "run.mi over udp: $r"
r=$(XTP_ROUTE_FILE=$W/lo.tsv ip netns exec $U "$REXX_BIN" $W/c.rex $W/keys other.x 10); [[ $r = "GOT 10" ]] && ok "the other carrier serves the others as before" || no "other.x over udp: $r"
sed "s/$(cut -f5 $W/keys | head -1)/$(key)/" $W/keys > $W/wrong; r=$(mi $W/wrong run.mi 10); [[ $r = NO* ]] && ok "a wrong key: ${r#*: }" || no "a wrong key: $r"
ip -n $I link set eth1 down; ip -n $I link set eth1 address 02:52:53:00:00:04 up; r=$(mi $W/keys run.mi 10); [[ $r = NO* ]] && grep -q "from 02:52:53:00:00:04 - not a peerage" $W/log && ok "the right key from another address: refused" || no "another address: $r"
kill $D; for i in $(seq 40); do kill -0 $D 2>/dev/null || break; sleep .1; done; kill -0 $D 2>/dev/null && no "the daemon does not end" || ok "the daemon ends"
[[ $bad = 0 ]] || cat $W/log
exit $bad
