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
#      by ooRexx gives the same dump; a QueueRecordCodec line round-trips byte for byte.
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
         oorexx_foreign_runtime_v0.22.6 oorexx_logging_v0.7; do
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
log "PASS netrexx_queue_fabric: crypto vectors, crypto identical to oorexx_crypto, QGRAPH1 and records byte-identical both ways"
