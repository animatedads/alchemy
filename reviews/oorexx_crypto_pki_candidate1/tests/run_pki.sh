#!/bin/sh
# Host-only test oracle. The implementation never executes a command.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
: "${FOREIGN_RUNTIME_SRC:?point to accepted Foreign Runtime rexx directory}"
: "${FOREIGN_RUNTIME_LIB:?point to accepted Foreign Runtime build directory}"
export REXX_PATH="$ROOT/src:$FOREIGN_RUNTIME_SRC${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$FOREIGN_RUNTIME_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export CRYPTO_PKI_BRIDGE="$ROOT/native/openssl_pki.bridge.json"
umask 077
CRYPTO_PKI_FIXTURE_ROOT=$(mktemp -d)
export CRYPTO_PKI_FIXTURE_ROOT
trap 'rm -rf -- "$CRYPTO_PKI_FIXTURE_ROOT"' EXIT HUP INT TERM
cd "$CRYPTO_PKI_FIXTURE_ROOT"
"${REXX:-rexx}" "$ROOT/tests/test_pki.rex"
openssl verify -x509_strict -purpose smimesign -verify_email test@example.test -CAfile ca.pem mail.pem
openssl verify -x509_strict -purpose sslserver -verify_hostname localhost -CAfile ca.pem tls.pem
openssl pkey -in mail.key -check -noout
openssl pkey -in mail.key -pubout > checked.pub
cmp checked.pub mail.pub
expect_fail() {
  if "$@" > /dev/null 2>&1; then echo "FAIL: accepted wrong identity or certificate purpose"; exit 1; fi
  echo "PASS: expected refusal: $*"
}
expect_fail openssl verify -x509_strict -purpose smimesign -verify_email wrong@example.test -CAfile ca.pem mail.pem
expect_fail openssl verify -x509_strict -purpose sslserver -verify_hostname wrong.test -CAfile ca.pem tls.pem
expect_fail openssl verify -x509_strict -purpose sslserver -CAfile ca.pem mail.pem
expect_fail openssl verify -x509_strict -purpose smimesign -CAfile ca.pem tls.pem
echo 'PASS strict X.509 native PKI qualification'
