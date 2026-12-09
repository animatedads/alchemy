#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
RT=${OOREXX_ROOT:-/mnt/data/_rto2_runtime/root}
REXX=${REXX_BIN:-$RT/usr/local/bin/rexx}
[[ -x "$REXX" ]] || { echo "missing ooRexx runtime" >&2; exit 66; }
export LD_LIBRARY_PATH="$HERE/deps:$HERE/deps/fast:$RT/usr/local/lib:$RT/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
export REXX_PATH="$HERE/rto2:$HERE/deps/qf:$HERE/deps/alchemy:$HERE/deps/fast/lib:$HERE/deps:$RT/usr/local/bin:${REXX_PATH:-}"
W=$(mktemp -d); LA= LB= JA= JB=
cleanup(){ set +e; for p in ${JA:-} ${JB:-} ${LA:-} ${LB:-};do [[ -n "$p" ]]&&kill -9 "$p" 2>/dev/null;done; for p in ${JA:-} ${JB:-} ${LA:-} ${LB:-};do [[ -n "$p" ]]&&wait "$p" 2>/dev/null;done; rm -rf "$W";}; trap cleanup EXIT
PSK=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
mkdir -p "$W/a" "$W/b"
waitmark(){ local f=$1 m=$2; for _ in $(seq 1 4800);do grep -Fq "$m" "$f" 2>/dev/null&&return 0; sleep .025;done; echo "missing $m" >&2; tail -100 "$f" >&2; return 1; }
start_listener(){ "$REXX" "$HERE/guest/rto2-qf-listener.rex" "$1" "$2" "$3" "$PSK" "$4" 127.0.0.1 127.0.0.1 >"$5" 2>&1 & echo $!; }
LA=$(start_listener A B 19431 "$W/a" "$W/la.log"); LB=$(start_listener B A 19432 "$W/b" "$W/lb.log")
waitmark "$W/la.log" 'RTO2 ingress READY node=A'; waitmark "$W/lb.log" 'RTO2 ingress READY node=B'
"$REXX" "$HERE/guest/rto2-count-job.rex" B SPARE A 127.0.0.1 19431 "$PSK" "$W/b" 1 INITIAL >"$W/b.log" 2>&1 & JB=$!
"$REXX" "$HERE/guest/rto2-count-job.rex" A ACTIVE B 127.0.0.1 19432 "$PSK" "$W/a" 1 INITIAL >"$W/a1.log" 2>&1 & JA=$!
waitmark "$W/a1.log" 'RTO2 LIVE READY-FOR-PLUG committed=5 value=5'; waitmark "$W/b.log" 'RTO2 SPARE COMMITTED seq=5 value=5'
kill -9 "$JA" "$LA"; wait "$JA" 2>/dev/null||true; wait "$LA" 2>/dev/null||true; JA=; LA=
"$REXX" "$HERE/host/rto2-send-control.rex" 127.0.0.1 19432 "$PSK" "$W/cb" 2 B >/dev/null
waitmark "$W/b.log" 'RTO2 LIVE DEGRADED logical=RUN1 node=B epoch=2 committed=5'
LA=$(start_listener A B 19431 "$W/a" "$W/la2.log"); waitmark "$W/la2.log" 'RTO2 ingress READY node=A'
"$REXX" "$HERE/guest/rto2-count-job.rex" A SPARE B 127.0.0.1 19432 "$PSK" "$W/a" 2 REJOIN >"$W/a2.log" 2>&1 & JA=$!
waitmark "$W/a2.log" 'RTO2 SPARE BASELINE seq=5 value=5 epoch=2'; waitmark "$W/b.log" 'RTO2 LIVE READY-FOR-SECOND-PLUG committed=10 value=10'; waitmark "$W/a2.log" 'RTO2 SPARE COMMITTED seq=10 value=10'
kill -9 "$JB" "$LB"; wait "$JB" 2>/dev/null||true; wait "$LB" 2>/dev/null||true; JB=; LB=
"$REXX" "$HERE/host/rto2-send-control.rex" 127.0.0.1 19431 "$PSK" "$W/ca" 3 A >/dev/null
waitmark "$W/a2.log" 'RTO2 SECOND FAILOVER PASS logical=RUN1 final=15 epoch=3'
for n in 1 2 3 4 5;do grep -qx "RUN1 $n" "$W/a1.log";done
for n in 6 7 8 9 10;do grep -qx "RUN1 $n" "$W/b.log";done
for n in 11 12 13 14 15;do grep -qx "RUN1 $n" "$W/a2.log";done
echo 'PASS local RTO2 continuous pair A 1..5 -> B 6..10 -> A 11..15 with two external kills'
