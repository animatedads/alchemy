#!/usr/bin/env bash
# The resolver with a DNS server of our own.  Needs root and a network and mount namespace; says SKIP without them.
# Coding: Claude (Opus 5.6), 23 Dec 2026, dev9.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; source "$ROOT/tests/runtime_env.sh"; cd "$ROOT"; export REXX_BIN="${REXX_BIN:-rexx}"
unshare -mn true 2>/dev/null || { echo "SKIP resolver_smoke: no namespaces here"; exit 0; }
T="$(mktemp)"; printf 'nameserver 127.0.0.1\noptions timeout:1 attempts:1\n' >"$T"
unshare -mn bash -c 'ip link set lo up && mount --bind "$1" "$(readlink -f /etc/resolv.conf)" || { echo "SKIP resolver_smoke: cannot set up"; exit 0; }
  python3 tests/resolver_dns.py & p=$!; sleep 1; "$REXX_BIN" tests/test_resolver.rex; r=$?; kill $p; [ $r = 0 ] && echo "resolver_smoke: PASS" || echo "resolver_smoke: FAIL"; exit $r' x "$T"; r=$?; rm -f "$T"; exit $r
