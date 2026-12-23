#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${SECURED_DISPATCH_ROOT:?}"
WORK="$(mktemp -d)"
trap 'rm -r "$WORK"' EXIT
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$WORK/key.pem" 2>/dev/null
openssl pkey -in "$WORK/key.pem" -pubout -out "$WORK/pub.pem"
export SMTP_DKIM_KEY="$WORK/key.pem" SMTP_DKIM_CAPTURE="$WORK/wire.eml"
cd "$ROOT"
"${REXX_BIN:-rexx}" "$SECURED_DISPATCH_ROOT/tests/with_crypto_provider.rex" tests/test_dkim_crypto_provider.rex
python3 tests/dkim_verify_fixture.py "$WORK/wire.eml" "$WORK/pub.pem"
