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
"$REXX" "$HERE/guest/rto2-qf-listener.rex" A B 19421 "$PSK" "$W/a" 127.0.0.1 127.0.0.1 >"$W/la.log" 2>&1 & LA=$!
"$REXX" "$HERE/guest/rto2-qf-listener.rex" B A 19422 "$PSK" "$W/b" 127.0.0.1 127.0.0.1 >"$W/lb.log" 2>&1 & LB=$!
waitmark(){ local f=$1 m=$2; for _ in $(seq 1 400);do grep -Fq "$m" "$f" 2>/dev/null&&return 0; sleep .025;done; echo "missing $m" >&2; cat "$f" >&2; return 1; }
waitmark "$W/la.log" 'RTO2 ingress READY node=A'
waitmark "$W/lb.log" 'RTO2 ingress READY node=B'
"$REXX" "$HERE/guest/rto2-count-job.rex" B SPARE A 127.0.0.1 19421 "$PSK" "$W/b" 1 WAN >"$W/b.log" 2>&1 & JB=$!
sleep .1
"$REXX" "$HERE/guest/rto2-count-job.rex" A ACTIVE B 127.0.0.1 19422 "$PSK" "$W/a" 1 WAN >"$W/a.log" 2>&1 & JA=$!
waitmark "$W/a.log" 'RTO2 LIVE READY-FOR-PLUG committed=5 value=5'
waitmark "$W/b.log" 'RTO2 SPARE COMMITTED seq=5 value=5'
for n in 1 2 3 4 5;do grep -qx "RUN1 $n" "$W/a.log";done
if grep -Eq '^RUN1 [1-5]$' "$W/b.log";then echo 'spare executed early' >&2; exit 1;fi
kill -9 "$JA" "$LA"; wait "$JA" 2>/dev/null||true; wait "$LA" 2>/dev/null||true; JA=; LA=
"$REXX" "$HERE/host/rto2-send-control.rex" 127.0.0.1 19422 "$PSK" "$W/control" 2 >"$W/control.log" 2>&1
waitmark "$W/b.log" 'RTO2 WAN FAILOVER PASS logical=RUN1 final=10 epoch=2'
for n in 6 7 8 9 10;do grep -qx "RUN1 $n" "$W/b.log";done
grep -Fq 'RTO2 SPARE PROMOTED logical=RUN1 node=B epoch=2 from=5 value=5' "$W/b.log"
echo '--- LIVE ---'; grep -E '^RUN1 |READY-FOR-PLUG' "$W/a.log"
echo '--- SPARE ---'; grep -E 'SPARE COMMITTED|SPARE PROMOTED|^RUN1 |WAN FAILOVER PASS' "$W/b.log"
echo 'PASS local RTO2 ACTIVE/SPARE external kill -> promoted continuation 1..5 -> 6..10'
