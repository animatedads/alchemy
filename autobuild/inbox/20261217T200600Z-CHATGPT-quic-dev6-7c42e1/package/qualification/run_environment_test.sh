#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
OOREXX_ROOT=${OOREXX_ROOT:-/usr/local}
REXX=${REXX:-$OOREXX_ROOT/bin/rexx}
OOREXX_INCLUDE=${OOREXX_INCLUDE:-$OOREXX_ROOT/include}
REPO_ROOT=${REPO_ROOT:-$(CDPATH= cd -- "$ROOT/../.." && pwd)}
SOCKET_PROVIDER_ROOT=${SOCKET_PROVIDER_ROOT:-$REPO_ROOT/packages/oorexx_socket_provider}
PORT=${QUIC_TEST_PORT:-28443}
WORK=$(mktemp -d "${TMPDIR:-/tmp}/quic-qualification.XXXXXXXX")
SERVER_PID=
cleanup() {
  if [ -n "$SERVER_PID" ]; then kill "$SERVER_PID" 2>/dev/null || true; fi
  rm -rf "$WORK"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
test -f "$SOCKET_PROVIDER_ROOT/src/SocketProvider.cls"
test "$(cat "$SOCKET_PROVIDER_ROOT/VERSION.txt")" = "0.1-dev14"
export LD_LIBRARY_PATH="$ROOT/lib:$OOREXX_ROOT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export REXX_PATH="$ROOT/src:$SOCKET_PROVIDER_ROOT/src${REXX_PATH:+:$REXX_PATH}"
make -C "$ROOT" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE"
ldd "$ROOT/lib/liboorexx_quic_native.so" > "$WORK/ldd.log"
if grep 'not found' "$WORK/ldd.log"; then exit 1; fi
openssl req -x509 -newkey rsa:2048 -nodes -days 1 \
  -subj '/CN=localhost' -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' \
  -keyout "$WORK/server.key" -out "$WORK/server.crt" >/dev/null 2>&1
timeout 30 "$REXX" "$ROOT/tests/test_contract.rex"
timeout 30 "$REXX" "$ROOT/tests/test_negotiation.rex"
run_pair() {
  name=$1
  port=$2
  timeout 40 "$REXX" "$ROOT/tests/${name}_server.rex" "$port" "$WORK/server.crt" "$WORK/server.key" > "$WORK/server.log" 2>&1 &
  SERVER_PID=$!
  sleep 1
  if ! timeout 35 "$REXX" "$ROOT/tests/${name}_client.rex" "$port" "$WORK/server.crt" > "$WORK/client.log" 2>&1; then
    cat "$WORK/client.log" "$WORK/server.log"; return 1
  fi
  if ! wait "$SERVER_PID"; then
    SERVER_PID=
    cat "$WORK/client.log" "$WORK/server.log"; return 1
  fi
  SERVER_PID=
  cat "$WORK/client.log" "$WORK/server.log"
}
run_pair quic_echo "$PORT"
run_pair quic_multiplex "$((PORT + 1))"
echo "PASS QUIC native, contract, negotiation, echo and multiplex"
