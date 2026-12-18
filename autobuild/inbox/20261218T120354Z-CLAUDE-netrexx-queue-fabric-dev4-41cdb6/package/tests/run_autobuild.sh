#!/usr/bin/env bash
# run_autobuild.sh -- qualification of netrexx_queue_fabric v0.1-dev2 against the estate's own ooRexx code:
#   1. the package's files against SHA256SUMS;
#   2. build.sh: NetRexx 5.20 Beta1 (~/Downloads, SHA-256 checked), the package jar and the tests;
#   3. QfCrypto against the RFC 4231, RFC 8439, FIPS 180-2 and RFC 8032 vectors;
#   4. QfCrypto identical to oorexx_crypto v0.8.6 (SHA-256, SHA-512, Ed25519 public key, sign, verify, secureEquals)
#      on a 256-byte message holding every byte value;
#   5. QGRAPH1 against Queue Fabric v0.9-dev11's own QueueGraphPayloadCodec: an ooRexx graph (every byte value,
#      empty strings, nil, nested Directory, Table, a shared array, a cycle, a QueueTransmissionEnvelope) decoded by
#      NetRexx re-encodes to the same bytes, and the same canonical dump on both sides; a NetRexx-built graph decoded
#      by ooRexx gives the same dump; a QueueRecordCodec line round-trips byte for byte;
#   6. the authenticated journal against Queue Fabric dev11's own QueueHmacSha512RecordProtector and
#      QueueEd25519CheckpointAuthority: both write the same 16-record, two-stream journal (HMAC key rotated mid-stream,
#      an Ed25519 checkpoint every 4 records) field for field; each reads the other's back to the same payloads; and
#      NetRexx refuses every tampering (changed payload, deleted or swapped record, replaced HMAC, untrusted or wrong
#      key, missing verifier, foreign or removed checkpoint, record moved to another stream, unauthenticated record)
#      with ooRexx's message, while signing, verify-only and key-ring readers all pass;
#   7. the socket transport (queue.transport/2 over TCP) against Queue Fabric dev11's own QueueSocketListener and
#      QueueSocketClientTransport, set up as the grid emulator's GridQf sets them up: NetRexx to NetRexx (delivery,
#      duplicate receipt, probe, and the refusals: wrong key, untrusted peer, wrong manager, missing queue, foreign
#      channel, forged source); ooRexx's sender to a NetRexx listener; NetRexx's client to an ooRexx listener
#      (with a duplicate); both listeners receive the same payloads; a wrong key is refused at HELLO both ways.
# Needs a JDK 15 or later and ooRexx (rexx on PATH).  Nothing is written in the repository.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026.
set -euo pipefail
PKG="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PKG"
export REPO_ROOT="${REPO_ROOT:-$(cd "$PKG/../.." && pwd)}"
P="$REPO_ROOT/packages"
log() { echo "$(date -u +%H:%M:%S) NETREXX-QF $*"; }
fail() { echo "$(date -u +%H:%M:%S) NETREXX-QF FAIL $*"; exit 1; }
log "== 1. package files"
sha256sum -c --quiet SHA256SUMS && log "SHA256SUMS ok"
REAL="$(command -v rexx)" || fail "needs ooRexx (rexx on PATH)"
for d in oorexx_queue_fabric_v0.9-dev11 oorexx_crypto_v0.8.6 alchemy_objects_v0.8 runtime_reference_v0.4 \
         oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7 single_time_service_v0.10.1; do
  [ -d "$P/$d" ] || fail "needs $P/$d"
done
W="$(mktemp -d "${TMPDIR:-/tmp}/netrexx_qf.XXXXXX")"
trap 'rm -rf "$W"' EXIT
log "== 2. build"
"$PKG/build.sh" "$W/out"
CP="$(cat "$W/out/classpath.txt"):$W/out/tests"
log "== 3. QfCrypto vectors"
java -cp "$CP" QfCryptoTest > "$W/vectors.out" 2>&1 || { grep -v 'Picked up' "$W/vectors.out"; fail "QfCrypto vectors"; }
grep -v 'Picked up' "$W/vectors.out"
grep -q '^PASS: QfCrypto vectors' "$W/vectors.out" || fail "QfCrypto vectors"
log "== 4. QfCrypto against oorexx_crypto"
CRYPTO_PATH="$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src"
REXX_PATH="$CRYPTO_PATH" "$REAL" "$PKG/tests/cross/crypto_oorexx.rex" > "$W/crypto_oorexx.out" 2>&1 \
  || { cat "$W/crypto_oorexx.out"; fail "crypto_oorexx exit $?"; }
java -cp "$CP" QfCryptoTest cross 2>&1 | grep -v 'Picked up' > "$W/crypto_netrexx.out"
cat "$W/crypto_netrexx.out"
cmp -s "$W/crypto_oorexx.out" "$W/crypto_netrexx.out" \
  || { diff "$W/crypto_oorexx.out" "$W/crypto_netrexx.out" || true; fail "QfCrypto differs from oorexx_crypto"; }
log "identical to oorexx_crypto"
log "== 5. QGRAPH1 and records against Queue Fabric dev11"
export REXX_PATH="$P/oorexx_queue_fabric_v0.9-dev11/src:$P/alchemy_objects_v0.8/src:$CRYPTO_PATH"
G="$W/graph"; mkdir -p "$G"
"$REAL" "$PKG/tests/cross/graph_oorexx.rex" encode "$G/o.qg" > "$G/o.log" 2>&1 || { cat "$G/o.log"; fail "ooRexx encode"; }
java -cp "$CP" QfCrossTest roundtrip "$G/o.qg" 2>&1 | grep -v 'Picked up' > "$G/n.dump"
cmp -s "$G/o.qg" "$G/o.qg.nrx" || fail "NetRexx re-encode of the ooRexx graph is not byte-identical"
log "ooRexx graph ($(wc -c < "$G/o.qg") bytes) re-encoded by NetRexx: byte-identical"
cmp -s "$G/o.qg.dump" "$G/n.dump" || { diff "$G/o.qg.dump" "$G/n.dump" | head -5 || true; fail "decoded graphs differ"; }
log "decoded graph: same canonical dump ($(wc -c < "$G/n.dump") bytes)"
cmp -s "$G/o.qg.rec" "$G/o.qg.rec.nrx" || fail "QueueRecordCodec line not byte-identical"
log "QueueRecordCodec line: byte-identical"
java -cp "$CP" QfCrossTest encode "$G/n.qg" 2>&1 | grep -v 'Picked up' || true
"$REAL" "$PKG/tests/cross/graph_oorexx.rex" decode "$G/n.qg" > "$G/o2.dump" 2>&1 || { cat "$G/o2.dump"; fail "ooRexx decode"; }
cmp -s "$G/n.qg.dump" "$G/o2.dump" || { diff "$G/n.qg.dump" "$G/o2.dump" | head -5 || true; fail "ooRexx reads the NetRexx graph differently"; }
log "NetRexx graph decoded by ooRexx: same canonical dump ($(wc -c < "$G/o2.dump") bytes)"
log "== 6. authenticated journal against Queue Fabric dev11 (the ooRexx side's Ed25519 is pure Rexx: about 40 s)"
export REXX_PATH="$P/oorexx_queue_fabric_v0.9-dev11/src:$P/alchemy_objects_v0.8/src:$CRYPTO_PATH"
J="$W/journal"; mkdir -p "$J"
"$REAL" "$PKG/tests/cross/journal_oorexx.rex" write "$J/o.jnl" > "$J/o.log" 2>&1 || { cat "$J/o.log"; fail "ooRexx journal write"; }
java -cp "$CP" QfJournalCross write "$J/n.jnl" 2>&1 | grep -v 'Picked up' || true
java -cp "$CP" QfJournalCross compare "$J/o.jnl" "$J/n.jnl" 2>&1 | grep -v 'Picked up' > "$J/compare.out" || true
cat "$J/compare.out"
grep -q '^IDENTICAL:' "$J/compare.out" || fail "NetRexx and ooRexx journals differ"
java -cp "$CP" QfJournalCross read "$J/o.jnl" 2>&1 | grep -v 'Picked up' > "$J/n_reads_o.txt" || true
"$REAL" "$PKG/tests/cross/journal_oorexx.rex" read "$J/n.jnl" > "$J/o_reads_n.txt" 2>&1 || { cat "$J/o_reads_n.txt"; fail "ooRexx read of the NetRexx journal"; }
[ -s "$J/n_reads_o.txt" ] || fail "NetRexx read nothing from the ooRexx journal"
cmp -s "$J/n_reads_o.txt" "$J/o_reads_n.txt" || { diff "$J/n_reads_o.txt" "$J/o_reads_n.txt" | head -5 || true; fail "journal readback differs"; }
log "each reads the other's journal: $(wc -l < "$J/n_reads_o.txt") records, same payloads"
java -cp "$CP" QfJournalCross tamper "$J/o.jnl" > "$J/tamper.out" 2>&1 || { grep -v 'Picked up' "$J/tamper.out"; fail "journal refusals"; }
grep -v 'Picked up' "$J/tamper.out"
grep -q '^PASS: journal refusals and readers' "$J/tamper.out" || fail "journal refusals"
log "== 7. socket transport against Queue Fabric dev11's socket listener and client (TCP on 127.0.0.1)"
export REXX_PATH="$P/oorexx_queue_fabric_v0.9-dev11/src:$P/alchemy_objects_v0.8/src:$CRYPTO_PATH:$P/single_time_service_v0.10.1/src"
S="$W/socket"; mkdir -p "$S"
waitport() {  # waitport FILE -- up to 30 s for a listener's port file
  for i in $(seq 1 300); do [ -s "$1" ] && return 0; sleep 0.1; done
  fail "no port file $1"
}
java -cp "$CP" QfSocketCross local > "$S/local.out" 2>&1 || { grep -v 'Picked up' "$S/local.out"; fail "NetRexx socket checks"; }
grep -v 'Picked up' "$S/local.out"
grep -q '^PASS: NetRexx socket transport' "$S/local.out" || fail "NetRexx socket checks"
( java -cp "$CP" QfSocketCross listen "$S" 3 > "$S/n_listen.out" 2>&1 & )
waitport "$S/N.port"
"$REAL" "$PKG/tests/cross/socket_oorexx.rex" send "$(cat "$S/N.port")" > "$S/o_send.out" 2>&1 || { cat "$S/o_send.out"; fail "ooRexx send"; }
cat "$S/o_send.out"
for i in $(seq 1 100); do grep -c '^got' "$S/n_listen.out" 2>/dev/null | grep -q 3 && break; sleep 0.1; done
[ "$(grep -c '^sent . ok' "$S/o_send.out")" = 3 ] || fail "ooRexx could not deliver to the NetRexx listener"
log "ooRexx sender to NetRexx listener: 3 delivered"
( "$REAL" "$PKG/tests/cross/socket_oorexx.rex" listen "$S" 4 > "$S/o_listen.out" 2>&1 & )
waitport "$S/O.port"
java -cp "$CP" QfSocketCross send "$(cat "$S/O.port")" 2>&1 | grep -v 'Picked up' > "$S/n_send.out" || true
cat "$S/n_send.out"
for i in $(seq 1 100); do grep -c '^got' "$S/o_listen.out" 2>/dev/null | grep -q 3 && break; sleep 0.1; done
[ "$(grep -c '^sent . ok' "$S/n_send.out")" = 3 ] || fail "NetRexx could not deliver to the ooRexx listener"
grep -q '^resent 1 1 DUP' "$S/n_send.out" || fail "the ooRexx listener did not report the resend as a duplicate"
log "NetRexx client to ooRexx listener: 3 delivered, the resend a duplicate"
grep '^got' "$S/n_listen.out" > "$S/n.got"; grep '^got' "$S/o_listen.out" > "$S/o.got"
cmp -s "$S/n.got" "$S/o.got" || { diff "$S/n.got" "$S/o.got" | head -4 || true; fail "the listeners received different payloads"; }
log "both listeners received the same payloads ($(wc -l < "$S/n.got") messages)"
BADKEY=$(printf 'ab%.0s' $(seq 1 32))
rm -f "$S/N.port"; ( java -cp "$CP" QfSocketCross listen "$S" 1 > "$S/n_bad.out" 2>&1 & ); waitport "$S/N.port"
"$REAL" "$PKG/tests/cross/socket_oorexx.rex" send "$(cat "$S/N.port")" "$BADKEY" > /dev/null 2>&1 || true
for i in $(seq 1 50); do grep -q 'HELLO_AUTHENTICATION_FAILED' "$S/n_bad.out" && break; sleep 0.1; done
grep -q 'refused HELLO_AUTHENTICATION_FAILED' "$S/n_bad.out" || fail "the NetRexx listener did not refuse a wrong key"
rm -f "$S/O.port"; ( "$REAL" "$PKG/tests/cross/socket_oorexx.rex" listen "$S" 1 > "$S/o_bad.out" 2>&1 & ); waitport "$S/O.port"
java -cp "$CP" QfSocketCross send "$(cat "$S/O.port")" "$BADKEY" > /dev/null 2>&1 || true
for i in $(seq 1 50); do grep -q 'HELLO_AUTHENTICATION_FAILED' "$S/o_bad.out" && break; sleep 0.1; done
grep -q 'HELLO_AUTHENTICATION_FAILED' "$S/o_bad.out" || fail "the ooRexx listener did not refuse a wrong key"
log "a wrong transport key is refused at HELLO both ways"
log "PASS netrexx_queue_fabric: crypto vectors, crypto identical to oorexx_crypto, QGRAPH1 and records byte-identical both ways, authenticated journal interchangeable with ooRexx, socket transport interchangeable with ooRexx both ways"
