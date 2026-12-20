#!/bin/sh
# Test-only harness. No external sockets. All children cleaned up.
set -eu
cd "$(dirname "$0")/.."
port=$(rexx tests/test_guard_socket.rex PORT)
case "$port" in ''|*[!0-9]*) echo "Invalid ephemeral port"; exit 2;; esac
work=$(mktemp -d)
pids=""
cleanup() {
  for pid in $pids; do kill "$pid" 2>/dev/null || :; done
  for pid in $pids; do wait "$pid" 2>/dev/null || :; done
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM HUP
for f in 4 6; do
  runner=src/dns_lab.rex
  [ "$f" = 4 ] || runner=src/dns_lab6.rex
  for mode in UDP-GUARDED TCP; do
    log="$work/$f-$mode.log"
    rexx "$runner" "$mode" "$port" fixtures/lab.zone > "$log" 2>&1 &
    pid=$!; pids="$pids $pid"
    n=0
    until grep -q '^LAB ' "$log"; do
      if ! kill -0 "$pid" 2>/dev/null; then cat "$log"; exit 3; fi
      n=$((n+1)); if [ "$n" -gt 100 ]; then cat "$log"; exit 3; fi
      sleep .1
    done
  done
done
for f in 4 6; do timeout 15 rexx tests/test_guard_socket.rex "$f" "$port"; done
