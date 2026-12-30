#!/bin/bash
# xtp_nodes.sh XTPDKIT [raw36|udp] -- an MI and two nodes, each with its own xtpd and starter, on this computer.  The runs of zone UKEU go over
# XTP: starter -> xtpd -> XTP session (encrypted, service key) -> xtpd -> hook -> starter.  raw36 needs root.
# raw36, dev5: the MI is a network namespace with one wire and no IP address, and its hop to its own node is XTP too, at level 2.
# udp: that hop is the TCP link of dev1, because level 2 needs root.
# XTPDKIT is the unpacked xtpd field kit (rexxos_node_deploy: xtpd/xtpd-field-kit.tar.gz).  Needs rexx and the paths of run_tests.sh.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026.
set -u; H=$(cd "$(dirname "$0")/.." && pwd); K=$1; CAR=${2:-raw36}; W=$(mktemp -d /tmp/umi_xtp.XXXXXX); bad=0
ok() { echo "PASS $*"; }; no() { echo "FAIL $*"; bad=1; }
P=$((46000 + RANDOM % 900)); if [ "$CAR" = raw36 ]; then LM="3 raw36 127.0.0.21"; LA="3 raw36 127.0.0.22"; else LM="4 udp 127.0.0.1:$P"; LA="4 udp 127.0.0.1:$((P+1))"; fi
PIDS=; MI=; NS=umimi$$; IF=umw$(($$ % 1000000)); trap 'ip netns del $NS 2>/dev/null; for p in $PIDS; do kill $p 2>/dev/null; done; sleep 2; [ -n "${KEEP:-}" ] && echo "kept $W" || rm -rf -- "${W:?}"' EXIT
# scratch keys, for this test only
key() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }; S=$(key); umask 077
for n in m a; do mkdir $W/$n $W/$n/state
  printf 'umi.run.m\t00000000000000a1\tencrypt\tchacha20poly1305\t%s\n' $S > $W/$n/service.keys
  printf 'socket %s\nservices %s\npeers %s\nkeys %s\nroutes %s\nlog %s\n' $W/$n/xtpd.sock $W/$n/services.txt $W/$n/peers.txt $W/$n/service.keys $W/$n/routes $W/$n/xtpd.log > $W/$n/xtpd.conf
done
echo "allow_uid $(id -u)" >> $W/m/xtpd.conf      # xtpd hears root, and who is named
echo "listen $LA" >> $W/a/xtpd.conf; : > $W/m/services.txt; [ "$CAR" = raw36 ] && echo "listen $LM" >> $W/m/xtpd.conf
[ "$CAR" = raw36 ] && FROM="3 raw36 127.0.0.1" || FROM="4 udp 127.0.0.1:9"
echo "a $LA" > $W/m/peers.txt; echo "m $FROM" > $W/a/peers.txt
echo "umi.run.m management encrypt exec $K/bin/kit-rexx $H/bin/umi-xtp-hook.rex m $W/a/xtp.sock" > $W/a/services.txt
xtpd() { $K/bin/kit-rexx $K/pkg/oorexx_xtpd_v0.1-dev4/bin/xtpd.rex $W/$1/xtpd.conf > $W/$1/xtpd.out 2>&1 & PIDS="$PIDS $!"; eval X$1=$!; for i in $(seq 100); do grep -q "running:" $W/$1/xtpd.log 2>/dev/null && return; sleep .1; done; no "xtpd $1 does not start"; cat $W/$1/xtpd.out; }
start() { rexx $H/bin/umi-starter.rex $W/$1/starter.conf $W/$1/state > $W/$1/out 2>&1 & PIDS="$PIDS $!"; eval S$1=$!; for i in $(seq 100); do grep -q "READY\|umi-starter:" $W/$1/out && break; sleep .1; done; grep -q READY $W/$1/out || { no "starter $1:"; cat $W/$1/out; }; }
key > $W/k1; if [ "$CAR" = raw36 ]; then      # the MI's own wire
  ip netns add $NS && ip link add $IF type veth peer name eth1 netns $NS && ip link set $IF address 02:52:53:01:00:03 up && ip -n $NS link set eth1 address 02:52:53:00:00:03 up || no "namespaces"
  printf 'umi.run.mi-bench\t00000000000000b1\tencrypt\tchacha20poly1305\t%s\n' $(cat $W/k1) > $W/mi.keys; cat $W/mi.keys >> $W/m/service.keys
  echo "umi.run.mi-bench management encrypt exec $K/bin/kit-rexx $H/bin/umi-xtp-hook.rex mi-bench $W/m/xtp.sock" >> $W/m/services.txt
  echo "mi-bench 2 l2 02:52:53:00:00:03@$IF" >> $W/m/peers.txt; echo "listen 2 l2 $IF umi.run.mi-bench" >> $W/m/xtpd.conf
  MI="ip netns exec $NS env REXX_PATH=$K/pkg/oorexx_xtp_v0.1-dev38/rexx:$REXX_PATH LD_LIBRARY_PATH=$K/native:$LD_LIBRARY_PATH XTP_ROUTE_FILE="
fi; T=$((P+10))
printf 'STARTER name=M zones=TEST most=1 heap=256 carry=16\nCALLER name=MI-BENCH zones=TEST,UKEU most=2 seconds=60 relay=1 heap=256\nLINK caller=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\nXTP door=%s xtpd=%s\nPEER name=A zones=UKEU me=MU-M xtp=a/umi.run.m\n' $T $((T+1)) $W/k1 $W/m/xtp.sock $W/m/xtpd.sock > $W/m/starter.conf
printf 'STARTER name=A zones=UKEU most=2 heap=256\nCALLER name=MU-M zones=UKEU most=2 seconds=60 heap=256\nXTP door=%s\nLINK caller=MU-M xtp=m\n' $W/a/xtp.sock > $W/a/starter.conf
[ -n "$MI" ] && { grep -v "^LINK caller=MI-BENCH" $W/m/starter.conf > $W/c && echo "LINK caller=MI-BENCH xtp=mi-bench" >> $W/c && mv $W/c $W/m/starter.conf; }
xtpd m; xtpd a; start a; start m; [ $bad = 0 ] && ok "two xtpd and two starters run, carrier $CAR"
printf 'PLACE name=M zones=UKEU,TEST me=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\n' $((T+1)) $T $W/k1 > $W/places
[ -n "$MI" ] && echo "PLACE name=M zones=UKEU,TEST me=MI-BENCH xtp=umi.run.mi-bench mac=02:52:53:01:00:03 nic=eth1 key=$W/mi.keys" > $W/places
timeout -s KILL 170 $MI rexx $H/tests/xtp_nodes.rex $W || bad=1
if [ -n "$MI" ]; then
  L=$(ss -ltnp 2>/dev/null | grep -c "pid=$Sm,"); [ "$L" = 0 ] && ok "the MI's own node has no TCP port for it either" || no "the starter of the MI's node listens on TCP"
  [ -z "$(ip -n $NS -4 addr show)" ] && grep -q "accepted: umi.run.mi-bench from mi-bench .*encrypt" $W/m/xtpd.log && ok "the MI has no IP address: its runs went over XTP level 2, encrypted" || no "the MI's hop"
  kill -9 $Xm; wait $Xm 2>/dev/null; mv $W/m/xtpd.log $W/m/xtpd.1.log; xtpd m
  timeout -s KILL 60 $MI rexx $H/tests/xtp_nodes.rex $W after "xtpd of the MI's node was killed and started again" || bad=1
fi
kill -9 $Xa; wait $Xa 2>/dev/null; mv $W/a/xtpd.log $W/a/xtpd.1.log; xtpd a
timeout -s KILL 60 $MI rexx $H/tests/xtp_nodes.rex $W after "xtpd of the other node was killed and started again" || bad=1
echo x > $W/a/state/stop; wait $Sa; start a
timeout -s KILL 60 $MI rexx $H/tests/xtp_nodes.rex $W after "the other starter was started again" || bad=1
grep -q "accepted: umi.run.m from m .* protection encrypt" $W/a/xtpd.log && ok "encrypted under the service key: $(cat $W/a/xtpd*.log | grep -c accepted:) sessions for all runs" || no "the sessions"
ps -eo args | grep -v grep | grep -q "umi-xtp-hook.rex m $W" && no "a hook is still there" || ok "no hook program stays"
L=$(ss -ltnp 2>/dev/null | grep -c "pid=$Sa,"); [ "$L" = 0 ] && ok "the other node's starter has no TCP port" || no "the other starter listens on TCP"
echo x > $W/a/state/stop; echo x > $W/m/state/stop; for i in $(seq 60); do kill -0 $Sm 2>/dev/null || kill -0 $Sa 2>/dev/null || break; sleep .1; done
kill -0 $Sm 2>/dev/null || kill -0 $Sa 2>/dev/null && no "a starter does not end" || ok "both starters end in order"
[ $bad = 0 ] || { tail -qn 5 $W/m/out $W/a/out $W/m/state/starter.log $W/a/state/starter.log $W/a/xtpd.log $W/m/xtpd.log; }
exit $bad
