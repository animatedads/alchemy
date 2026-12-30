#!/usr/bin/env bash
# Qualification asked by ChatGPT (REQ-00009493): N real native XTP named-service sends from one MI-mode Queue
# Fabric manager that is never recreated; RSS, tmpfs and counters observed; RESULTs lost after the receiver
# accepted the transfer; nothing pending at the end.  One MU (the grid's receiver: QueueXtpRequestHandler in
# QueueXtpSessionService) and one MI in network namespaces on an L2 bridge.  The MI's work directory is a tmpfs.
# Needs root.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 10 Dec 2026.
#   KIT=<G6 kit grid dir, native XTP built> REXX_BIN=<rexx> bash tests/it_qualify.sh [N [LOSE_EVERY]]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
: "${KIT:?KIT: the grid kit directory, native XTP built}" "${REXX_BIN:?REXX_BIN}"
N=${1:-30000}; LOSE=${2:-997}
T=$(mktemp -d); NS="qfq$$"
cleanup() { for p in ${PIDS:-}; do kill "$p" 2>/dev/null || true; done; umount "$T/mi1-work" 2>/dev/null || true
  for x in mu mi1; do ip netns del "$NS$x" 2>/dev/null || true; done; rm -rf "$T"; }
trap cleanup EXIT
for x in mu mi1; do ip netns add "$NS$x"; ip -n "$NS$x" link set lo up; done
ip -n "${NS}mu" link add br0 type bridge; ip -n "${NS}mu" link set br0 up
ip link add "qa$$" type veth peer name "qb$$"
ip link set "qa$$" netns "${NS}mi1"; ip -n "${NS}mi1" link set "qa$$" name eth0; ip -n "${NS}mi1" link set eth0 up
ip link set "qb$$" netns "${NS}mu"; ip -n "${NS}mu" link set "qb$$" master br0; ip -n "${NS}mu" link set "qb$$" up
mac() { ip -n "$1" -o link show "$2" | grep -o 'link/ether [0-9a-f:]*' | cut -d' ' -f2; }
BR=$(mac "${NS}mu" br0); M1=$(mac "${NS}mi1" eth0)
K1=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
printf 'GRID.MN.T1\t2\tl2\t%s\tbr0\t10\t1\n' "$M1" > "$T/mu.routes"
printf 'GRID.MU.TEST\t2\tl2\t%s\teth0\t5\t1\n' "$BR" > "$T/mi1.routes"
printf 'GRID.MN.T1|grid-node|k1|%s|l2|%s|REG.T1|GRID.REG.T1|GRID\n' "$K1" "$M1" > "$T/mu.manifest"
mkdir -p "$T/mi1-work" "$T/mu-root"; mount -t tmpfs -o size=64m tmpfs "$T/mi1-work"
export LD_LIBRARY_PATH="$KIT/xtp/dev38/lib:$KIT/deps/fast:$KIT/deps/fast/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$HERE:$KIT/xtp/dev38/rexx:$KIT/deps/socket-provider-dev14/src:$KIT/deps/qf:$KIT/deps:$KIT/deps/fast/lib:$KIT/deps/alchemy:$KIT/grid:$KIT/rto2:$KIT/host:$(dirname "$REXX_BIN")"
XTP_ROUTE_FILE="$T/mu.routes" QF_XTP_RECEIVER_RECEIPTS=${QF_XTP_RECEIVER_RECEIPTS:-} QF_XTP_RECEIPT_RENEW=${QF_XTP_RECEIPT_RENEW:-} ip netns exec "${NS}mu" "$REXX_BIN" "$HERE/it_qualify_server.rex" GRID.MN.T1 GRID.MU.TEST "$T/mu-root" "$T/mu.manifest" 0 l2 "$LOSE" >"$T/server.out" 2>"$T/server.err" & SPID=$!; PIDS="$SPID"
for _ in $(seq 1 200); do grep -q READY "$T/server.out" 2>/dev/null && break; sleep .1; done
grep -q READY "$T/server.out" || { echo "FAIL server did not start"; cat "$T/server.err"; exit 1; }
echo "INFO N=$N, every ${LOSE}th RESULT lost after acceptance; MI work on tmpfs; receiver receipts=${QF_XTP_RECEIVER_RECEIPTS:-legacy} renew=${QF_XTP_RECEIPT_RENEW:-off}"
rc=0
XTP_ROUTE_FILE="$T/mi1.routes" ip netns exec "${NS}mi1" "$REXX_BIN" "$HERE/it_qualify_client.rex" "$T/mi1.routes" GRID.MU.TEST GRID.MN.T1 "$K1" "$N" "$T/mi1-work" 2>&1 | tee "$T/c1.out" || rc=1
grep -q '^FAIL' "$T/c1.out" && rc=1
echo "== MI tmpfs: $(df -k "$T/mi1-work" | awk 'NR==2{print $3" kB used of "$2}')"
echo "== MU server: $(grep -c 'QF XTP SESSION SERVED' "$T/server.err") served, $(grep -c 'QF XTP SESSION DROPPED' "$T/server.err") dropped"
grep 'QUALSRV' "$T/server.err" | awk 'NR==1||NR%5==0' | sed 's/^/  /'
grep 'QF XTP SESSION DROPPED' "$T/server.err" | grep -v 'RESULT lost' | head -3 | sed 's/^/  unexpected: /' || true
echo "== MU receiver time per served session (mean ms, per 1000):"
grep 'QF XTP SESSION SERVED' "$T/server.err" | sed 's/.* ms=//' | awk '{s+=$1; n++} n%1000==0{printf "  %d: %.1f\n", NR, s/1000; s=0}' | awk 'NR==1||NR%5==0'
echo "== MU root: $(du -sk "$T/mu-root" | cut -f1) kB; files: $(find "$T/mu-root" -type f | wc -l)"
ls -la "$T/mu-root" | head -12 | sed 's/^/  /'
kill -9 "$SPID" 2>/dev/null || true
[[ $rc -eq 0 ]] && echo "PASS qualification: $N native XTP sends, one MI-mode manager, lost RESULTs recovered, nothing pending" || echo "FAIL qualification"
exit $rc
