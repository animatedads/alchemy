#!/bin/bash
# bench.sh WORK -- tests/bench.rex with its own starter and link.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
# Not part of run_tests.sh: it needs the Bench and its engines on REXX_PATH, which are other chats' packages.
set -u; H=$(cd "$(dirname "$0")/.." && pwd); X=${1:?WORK}; mkdir -p "$X"; p=$((20000+RANDOM%9000))
(umask 077; od -An -tx1 -N32 /dev/urandom | tr -d ' \n' > "$X/k")
printf 'STARTER name=T-UMI zones=UKEU most=2\nCALLER name=MI-BENCH zones=UKEU most=2 seconds=60\nLINK caller=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\n' $p $((p+1)) "$X/k" > "$X/s.conf"
printf 'PLACE name=T-UMI zones=UKEU me=MI-BENCH listen=127.0.0.1:%s to=127.0.0.1:%s key=%s\n' $((p+1)) $p "$X/k" > "$X/places.conf"
rexx "$H/bin/umi-starter.rex" "$X/s.conf" "$X/st" > "$X/out" 2>&1 & s=$!
for i in $(seq 100); do grep -q READY "$X/out" && break; sleep 0.1; done
rexx "$H/tests/bench.rex" "$X"; rc=$?
touch "$X/st/stop"; wait $s; exit $rc
