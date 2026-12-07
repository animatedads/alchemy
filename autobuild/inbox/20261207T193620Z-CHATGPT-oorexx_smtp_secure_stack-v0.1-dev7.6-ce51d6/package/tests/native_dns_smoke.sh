#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'if [ -n "${pid:-}" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi; rm -r "$WORK"' EXIT
python3 "$ROOT/tests/native_dns_fixture.py" "$WORK/ready" &
pid=$!
for _ in $(seq 1 100); do [ -s "$WORK/ready" ] && break; sleep .05; done
[ -s "$WORK/ready" ]
cd "$ROOT"
OOSOCKETS_TEST_DNS="1 1 127.0.0.1 $(cat "$WORK/ready")" "${REXX_BIN:-rexx}" tests/test_native_dns.rex
