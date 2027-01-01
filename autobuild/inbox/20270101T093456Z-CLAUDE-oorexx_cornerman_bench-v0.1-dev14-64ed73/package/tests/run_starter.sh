#!/bin/bash
# run_starter.sh - Cornerman, the bench and rexxos_umi_starter as three programs; the programs run in µMIs that the starter
# starts.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 25 December 2026; the set-up of starter and link follows the grid
# chat's tests/bench.sh (Claude (Opus 5.6)).  Needs the GRID_UMI_ variables, GRID_REXX and GRID_PATH (the grid emulator's bin
# and src and what they require).  Not in integration.json: it needs QEMU.
set -u; here=$(cd "$(dirname "$0")/.." && pwd); P="$ALCHEMY_REPO_ROOT/packages"; H="$P/rexxos_umi_starter_v0.1-dev7"; X=$(mktemp -d); p=$((20000+RANDOM%9000))
F="$H/src:$P/oorexx_unix_socket_v0.6:$P/oorexx_cornerman_v0.1-dev44:$P/oorexx_queue_fabric_v0.9-dev15/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/alchemy_objects_v0.8/src:$P/oorexx_socket_provider/src:$GRID_PATH"
(umask 077; od -An -tx1 -N32 /dev/urandom | tr -d ' \n' > "$X/k")
printf 'STARTER name=T-UMI zones=US most=2\nCALLER name=MI-BENCH zones=US most=2 heap=64 seconds=60\nLINK caller=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\n' $p $((p+1)) "$X/k" > "$X/s.conf"
printf 'PLACE name=T-UMI zones=US me=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\n' $((p+1)) $p "$X/k" > "$X/places.conf"
REXX_PATH="$F" LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native" rexx "$H/bin/umi-starter.rex" "$X/s.conf" "$X/st" > "$X/out" 2>&1 & s=$!
for i in $(seq 100); do grep -q READY "$X/out" && break; sleep 0.1; done; tail -2 "$X/out"
MORE_REXX_PATH="$H/src:$GRID_PATH" sh "$here/run_cornerman.sh" BenchUmiPlaces.cls BenchUmiPlaces "$X/places.conf" 2 64; rc=$?
touch "$X/st/stop"; wait $s; [ -n "${KEEP:-}" ] && { echo "starter work $X"; cp "$X/out" /tmp/starter.out; } || rm -rf "$X"; exit $rc
