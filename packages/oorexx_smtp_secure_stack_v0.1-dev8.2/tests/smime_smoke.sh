#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REXX_BIN="${REXX_BIN:-rexx}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj '/CN=SMTP Test CA' -keyout "$TMP/ca.key" -out "$TMP/ca.pem" >/dev/null 2>&1
openssl req -newkey rsa:2048 -nodes -subj '/CN=Alice/emailAddress=alice@example.org' -addext 'subjectAltName=email:alice@example.org' -keyout "$TMP/alice.key" -out "$TMP/alice.csr" >/dev/null 2>&1
printf 'subjectAltName=email:alice@example.org\nextendedKeyUsage=emailProtection\n' > "$TMP/ext.cnf"
openssl x509 -req -in "$TMP/alice.csr" -CA "$TMP/ca.pem" -CAkey "$TMP/ca.key" -CAcreateserial -days 2 -extfile "$TMP/ext.cnf" -out "$TMP/alice.pem" >/dev/null 2>&1
printf 'From: alice@example.org\r\nTo: bob@example.net\r\nSubject: signed\r\nMIME-Version: 1.0\r\nContent-Type: text/plain\r\n\r\nhello signed world\r\n' > "$TMP/plain.eml"
openssl smime -sign -from alice@example.org -to bob@example.net -subject signed -in "$TMP/plain.eml" -signer "$TMP/alice.pem" -inkey "$TMP/alice.key" -out "$TMP/signed.eml" >/dev/null 2>&1
openssl smime -sign -nodetach -from alice@example.org -to bob@example.net -subject signed -in "$TMP/plain.eml" -signer "$TMP/alice.pem" -inkey "$TMP/alice.key" -out "$TMP/opaque.eml" >/dev/null 2>&1
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -subj '/CN=Unrelated CA' -keyout "$TMP/other.key" -out "$TMP/other.pem" >/dev/null 2>&1
# As they come over SMTP: every line ends in CRLF.
for f in signed opaque; do sed -i 's/\r*$/\r/' "$TMP/$f.eml"; done
cp "$TMP/signed.eml" "$TMP/tampered.eml"
python3 - "$TMP/tampered.eml" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]); b=p.read_bytes(); b=b.replace(b'hello signed world',b'hello tamper world',1); p.write_bytes(b)
PY
export SMTP_TEST_OPAQUE="$TMP/opaque.eml" SMTP_TEST_OTHER_CA="$TMP/other.pem"
export SMTP_TEST_CA="$TMP/ca.pem" SMTP_TEST_SIGNED="$TMP/signed.eml" SMTP_TEST_TAMPERED="$TMP/tampered.eml" SMTP_TEST_PLAIN="$TMP/plain.eml"
cd "$ROOT"
"$REXX_BIN" tests/test_smime_verifier.rex

# Comparative command-provider baseline using the same fixture, including both
# CMS verification and certificate identity/fingerprint extraction.
python3 - "$TMP" <<'PYBENCH'
from pathlib import Path
import subprocess, sys, time
p=Path(sys.argv[1]); n=30; t=time.perf_counter()
for _ in range(n):
    subprocess.run(["openssl","cms","-verify","-verify_retcode","-in",str(p/"signed.eml"),"-CAfile",str(p/"ca.pem"),"-signer",str(p/"signer.pem"),"-out",str(p/"verified")],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    subprocess.run(["openssl","x509","-in",str(p/"signer.pem"),"-noout","-email","-fingerprint","-sha256"],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
print(f"CMS_COMMAND_REFERENCE count={n} elapsed_seconds={time.perf_counter()-t:.6f}")
PYBENCH
