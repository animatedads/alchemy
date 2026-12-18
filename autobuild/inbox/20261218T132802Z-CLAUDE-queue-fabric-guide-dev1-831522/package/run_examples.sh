#!/usr/bin/env bash
# run_examples.sh -- runs every example in this guide and checks what it prints:
#   01 and 02 in ooRexx; then 03 over TCP in all four pairings (ooRexx or NetRexx sending, ooRexx or NetRexx
#   receiving), three messages each; then a sender with the wrong key, which must be refused.
# Run it from an Alchemy repository checkout (REPO_ROOT, default two folders up).  Needs ooRexx (rexx on PATH), a
# JDK 15 or later, and the NetRexx 5.20 Beta1 zip (~/Downloads/NetRexx-5.20-Beta1.zip or NETREXX_ZIP).
# Nothing is written in the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
export REPO_ROOT="${REPO_ROOT:-$(cd "$HERE/../.." && pwd)}"
P="$REPO_ROOT/packages"
log() { echo "$(date -u +%H:%M:%S) QF-GUIDE $*"; }
fail() { echo "$(date -u +%H:%M:%S) QF-GUIDE FAIL $*"; exit 1; }
command -v rexx > /dev/null || fail "needs ooRexx (rexx on PATH)"
command -v java > /dev/null || fail "needs a JDK"
W="$(mktemp -d "${TMPDIR:-/tmp}/qf_guide.XXXXXX")"
trap 'pkill -f "$W/" 2>/dev/null || true; rm -rf "$W"' EXIT
# ooRexx: Queue Fabric v0.9-dev11 and what it needs (as the grid emulator sets them)
export REXX_PATH="$P/oorexx_queue_fabric_v0.9-dev11/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/single_time_service_v0.10.1/src"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

log "== 01 one queue manager: put, claim, ack"
( cd "$HERE/examples" && rexx 01_local_queue.rex ) | tee "$W/01.out"
grep -q '^claimed: kind customer-block, block 3, second file mock_uk_customers.csv$' "$W/01.out" || fail "01"
grep -q '^queue depth now 0$' "$W/01.out" || fail "01: depth"

log "== 02 two queue managers and a channel"
( cd "$HERE/examples" && rexx 02_two_managers.rex ) | tee "$W/02.out"
grep -q '^QM.B got: hello from QM.A, n=1; receipts on QM.B: 1$' "$W/02.out" || fail "02"

log "== build netrexx_queue_fabric v0.1-dev4 and the NetRexx examples"
bash "$P/netrexx_queue_fabric_v0.1-dev4/build.sh" "$W/qf" > "$W/build.log" 2>&1 || { cat "$W/build.log"; fail "netrexx_queue_fabric build"; }
mkdir -p "$W/nrx"; cp "$HERE/examples/Inbox.nrx" "$HERE/examples/Send.nrx" "$W/nrx/"
( cd "$W/nrx" && java -cp "$W/qf/netrexx/lib/NetRexxF.jar:$W/qf/netrexx-queue-fabric.jar" org.netrexx.process.NetRexxC -nologo -sourcedir Inbox.nrx Send.nrx ) > "$W/nrxc.log" 2>&1 || true
[ "$(grep -c "successful" "$W/nrxc.log")" = 2 ] || { cat "$W/nrxc.log"; fail "Inbox.nrx and Send.nrx did not compile"; }
CP="$W/qf/netrexx/runlib/NetRexxR.jar:$W/qf/netrexx-queue-fabric.jar:$W/nrx"
jv() { java -cp "$CP" "$@" 2> >(grep -v '^Picked up' >&2); }

export QF_KEY="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"   # a fresh 32-byte key, in the environment only
pair() {  # pair RECEIVER SENDER [KEY] -- RECEIVER and SENDER are oorexx or netrexx; each run has its own folder
  local rx="$1" tx="$2" d="$W/$1-$2${3:+-wrongkey}"; mkdir -p "$d"
  log "== 03 TCP: $tx sends 3 messages to $rx"
  # under timeout: a receiver nobody reaches must fail the run, not hang it
  if [ "$rx" = oorexx ]; then ( cd "$HERE/examples" && timeout 60 rexx 03_inbox.rex "$d" 3 ) > "$d/inbox.out" 2>&1 &
  else timeout 60 java -cp "$CP" Inbox "$d" 3 2>&1 | grep -v '^Picked up' > "$d/inbox.out" &
  fi
  local inbox=$!
  for i in $(seq 100); do [ -f "$d/inbox.port" ] && break; sleep 0.1; done
  [ -f "$d/inbox.port" ] || { cat "$d/inbox.out"; fail "$rx inbox did not start"; }
  local port; port="$(cat "$d/inbox.port")"
  if [ "$tx" = oorexx ]; then ( cd "$HERE/examples" && QF_KEY="${3:-$QF_KEY}" rexx 03_send.rex "$port" 3 ) > "$d/send.out" 2>&1
  else QF_KEY="${3:-$QF_KEY}" jv Send "$port" 3 > "$d/send.out"
  fi
  wait "$inbox" || true
  cat "$d/send.out" "$d/inbox.out" | grep -v '^Picked up'
}
for rx in oorexx netrexx; do
  for tx in oorexx netrexx; do
    pair "$rx" "$tx"
    d="$W/$rx-$tx"; from=ooRexx; [ "$tx" = netrexx ] && from=NetRexx
    [ "$(grep -c "sent [123]$" "$d/send.out")" = 3 ] || fail "$tx -> $rx: not all sent"
    for i in 1 2 3; do grep -q "^QM.IN got: hello, n=$i, from $from$" "$d/inbox.out" || fail "$tx -> $rx: message $i missing"; done
  done
done

log "== 03 TCP with the wrong key: refused, nothing delivered"
pair oorexx netrexx "$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')"
d="$W/oorexx-netrexx-wrongkey"
[ "$(grep -c "refused" "$d/send.out")" = 3 ] || fail "wrong key: not refused"
if grep -q "^QM.IN got" "$d/inbox.out"; then fail "wrong key: a message was delivered"; fi

log "PASS: 01, 02, and 03 over TCP in all four ooRexx/NetRexx pairings; a wrong key is refused"
