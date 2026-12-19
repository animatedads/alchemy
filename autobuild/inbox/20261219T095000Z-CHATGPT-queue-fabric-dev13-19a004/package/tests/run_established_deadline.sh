#!/usr/bin/env bash
# Private host-only loopback qualification; native Crypto and clock required.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${QF_DEADLINE_BRIDGE:?accepted monotonic bridge required}"
: "${QF_CRYPTO_FOREIGN_BRIDGE:?accepted Crypto bridge required}"
test -f "$QF_DEADLINE_BRIDGE"
test -f "$QF_CRYPTO_FOREIGN_BRIDGE"
WORK=$(mktemp -d)
server_pid= idle_pid=
cleanup() {
  for pid in "$server_pid" "$idle_pid"; do
    if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
  done
  rm -rf "$WORK"
}
trap cleanup EXIT
export REXX_PATH="$ROOT/src:$(dirname "$(command -v rexx)"):${REXX_PATH:-}"
KEY=$(printf '22%.0s' {1..64})
wait_port() {
  local file=$1 pid=$2
  for _ in {1..100}; do
    [[ -s "$file" ]] && return
    kill -0 "$pid" 2>/dev/null || return 1
    sleep .05
  done
  return 1
}
cd "$WORK"
timeout -k 2 30 rexx "$ROOT/tests/deadline_socket_server.rex" "$WORK/b $WORK/port $WORK/status $KEY 10 2" >"$WORK/server.log" 2>&1 &
server_pid=$!
wait_port "$WORK/port" "$server_pid" || { cat "$WORK/server.log"; exit 1; }
PORT=$(tr -d '\r\n' <"$WORK/port")
timeout -k 1 10 rexx "$ROOT/tests/deadline_idle_peer.rex" "CLIENT $PORT" >"$WORK/idle.log" 2>&1 &
idle_pid=$!
# First session must expire while its peer is still connected.
for _ in {1..100}; do
  grep -qF 'PASS receiver established session expired' "$WORK/server.log" && break
  kill -0 "$server_pid" 2>/dev/null || { cat "$WORK/server.log"; exit 1; }
  sleep .05
done
grep -F 'PASS receiver established session expired' "$WORK/server.log"
kill -0 "$idle_pid"
timeout -k 2 15 rexx "$ROOT/tests/deadline_socket_client.rex" "$WORK/a $PORT $KEY"
wait "$server_pid" || { cat "$WORK/server.log"; exit 1; }
server_pid=
cat "$WORK/server.log"
grep -F 'NATIVE CRYPTO AND MONOTONIC CONFIGURED' "$WORK/server.log"
grep -F 'connections=2;authenticated=1;accepted=1;rejected=1' "$WORK/status"
grep -F 'depth=1;receipts=1' "$WORK/status"
recovered=$(rexx "$ROOT/tests/socket_recover.rex" "$WORK/b")
[[ "$recovered" == *"depth=1;receipts=1;kind=render;step2=encode;correlation=socket-42"* ]]
wait "$idle_pid"
idle_pid=
timeout -k 1 12 rexx "$ROOT/tests/deadline_idle_peer.rex" "SERVER $WORK/silent-port" >"$WORK/silent.log" 2>&1 &
idle_pid=$!
wait_port "$WORK/silent-port" "$idle_pid" || { cat "$WORK/silent.log"; exit 1; }
PORT=$(tr -d '\r\n' <"$WORK/silent-port")
# Existing sender fixture checks failed pump, READY retained, deliveryCount=1,
# backoutCount=0, and exact error evidence. No matching receipt => no ACK.
timeout -k 2 10 rexx "$ROOT/tests/deadline_socket_client.rex" "$WORK/a-stalled $PORT $KEY SESSION_DEADLINE"
kill -0 "$idle_pid"
wait "$idle_pid"
idle_pid=
echo 'PASS established socket deadline, healthy next session, and sender retention'
