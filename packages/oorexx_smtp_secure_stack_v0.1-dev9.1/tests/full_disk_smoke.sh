#!/usr/bin/env bash
# Needs root and a mount namespace; says SKIP without them.  Coding: Claude (Opus 5.6), 23 Dec 2026, dev9.1.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; source "$ROOT/tests/runtime_env.sh"; cd "$ROOT"; export REXX_BIN="${REXX_BIN:-rexx}"
unshare -m true 2>/dev/null || { echo "SKIP full_disk_smoke: no namespaces here"; exit 0; }
T="$(mktemp -d)"; unshare -m bash -c 'mount -t tmpfs -o size=3m tmpfs "$1" 2>/dev/null || { echo "SKIP full_disk_smoke: cannot mount"; exit 0; }
  head -c 1000000 /dev/zero >"$1/filler"; mkdir "$1/store"; "$REXX_BIN" tests/test_full_disk.rex "$1" && echo "full_disk_smoke: PASS" || { echo "full_disk_smoke: FAIL"; exit 1; }' x "$T"; r=$?; rmdir "$T"; exit $r
