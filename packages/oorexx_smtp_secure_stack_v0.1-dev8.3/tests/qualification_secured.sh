#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/tests/runtime_env.sh"
: "${SECURED_DISPATCH_ROOT:?}"
WORK="$(mktemp -d)"
trap 'rm -r "$WORK"' EXIT
export SMTP_TEST_TMP="$WORK/store"
"$ROOT/native/build_resolver.sh" "$WORK"
export LD_LIBRARY_PATH="$WORK:$LD_LIBRARY_PATH"
export SMTP_SECURED_DKIM_TEST_KEY="$WORK/alice.key"
# All private keys are ephemeral fixture keys, not application user keys.
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj '/CN=SMTP Secure Test CA' -keyout "$WORK/ca.key" -out "$WORK/ca.pem" >/dev/null 2>&1
openssl req -newkey rsa:2048 -nodes -subj '/CN=Alice/emailAddress=alice@rasenfalcon.test' -keyout "$WORK/alice.key" -out "$WORK/alice.csr" >/dev/null 2>&1
printf 'subjectAltName=email:alice@rasenfalcon.test\nextendedKeyUsage=emailProtection\n' > "$WORK/ext.cnf"
openssl x509 -req -in "$WORK/alice.csr" -CA "$WORK/ca.pem" -CAkey "$WORK/ca.key" -CAcreateserial -days 2 -extfile "$WORK/ext.cnf" -out "$WORK/alice.pem" >/dev/null 2>&1
printf 'Content-Type: text/plain\r\n\r\nsigned draft data\r\n' > "$WORK/plain.eml"
openssl smime -sign -in "$WORK/plain.eml" -signer "$WORK/alice.pem" -inkey "$WORK/alice.key" -from alice@rasenfalcon.test -to someone@example.test -subject 'Secured signed draft' -out "$WORK/signed.eml" >/dev/null 2>&1
python3 - "$WORK/signed.eml" <<'PYFIX'
from pathlib import Path
import sys
p=Path(sys.argv[1]); p.write_bytes(p.read_bytes().replace(b"\r\n",b"\n").replace(b"\n",b"\r\n"))
PYFIX
export SMTP_SECURED_CA="$WORK/ca.pem" SMTP_SECURED_SIGNED="$WORK/signed.eml"
cd "$ROOT"
 "${REXX_BIN:-rexx}" tests/test_crypto_profile_startup.rex
"${REXX_BIN:-rexx}" "$SECURED_DISPATCH_ROOT/tests/with_crypto_provider.rex" tests/test_secured_submission.rex

"$ROOT/tests/dkim_crypto_smoke.sh"
