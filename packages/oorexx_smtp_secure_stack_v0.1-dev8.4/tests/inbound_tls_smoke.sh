#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'if [ -n "${pid:-}" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi; rm -r "$WORK"' EXIT
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=localhost -keyout "$WORK/key.pem" -out "$WORK/cert.pem" >/dev/null 2>&1
cd "$ROOT"
"${REXX_BIN:-rexx}" tests/tls_fixture_server.rex "$WORK/ready" "$WORK/cert.pem" "$WORK/key.pem" "$ROOT/bridge" >"$WORK/server.log" 2>&1 &
pid=$!
for _ in $(seq 1 100); do [ -s "$WORK/ready" ] && break; sleep .05; done
[ -s "$WORK/ready" ] || { cat "$WORK/server.log"; exit 1; }
python3 tests/tls_wire_smoke.py
wait "$pid"
pid=""
