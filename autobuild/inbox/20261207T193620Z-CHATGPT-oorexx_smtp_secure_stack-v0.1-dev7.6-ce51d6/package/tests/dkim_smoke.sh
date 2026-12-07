#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -r "$WORK"' EXIT
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$WORK/key.pem" 2>/dev/null
openssl pkey -in "$WORK/key.pem" -pubout -out "$WORK/pub.pem"
cd "$ROOT"
"${REXX_BIN:-rexx}" tests/test_dkim_signer.rex "$WORK/key.pem" "$WORK/wire.eml"
python3 tests/dkim_verify_fixture.py "$WORK/wire.eml" "$WORK/pub.pem"
