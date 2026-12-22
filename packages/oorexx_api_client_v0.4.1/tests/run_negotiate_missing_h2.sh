#!/bin/sh
# Standalone regression; no HTTP/2 bridge, nghttp2 build, or Python h2 required.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
REXX=${REXX:-rexx}
: "${FOREIGN_RUNTIME_HOME:?set FOREIGN_RUNTIME_HOME to extracted oorexx_foreign_runtime_v0.22.6}"
export REXX_PATH="$ROOT/src:$FOREIGN_RUNTIME_HOME/rexx${OO_REXX_BIN:+:$OO_REXX_BIN}${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="${OO_REXX_LIB:+$OO_REXX_LIB:}$FOREIGN_RUNTIME_HOME/build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
tmp=$(mktemp -d)
pid=
cleanup() {
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
openssl req -x509 -nodes -newkey rsa:2048 -days 2 -config "$ROOT/tests/tls/openssl.cnf" -keyout "$tmp/key.pem" -out "$tmp/cert.pem" >"$tmp/cert.log" 2>&1
# Physically omit the optional H2 manifest and library.
cp "$ROOT"/bridge/openssl_*.bridge.json "$tmp/"
API_TEST_OFFER_H2=1 API_TEST_CERT="$tmp/cert.pem" API_TEST_KEY="$tmp/key.pem" python3 "$ROOT/tests/tls/server.py" >"$tmp/server.log" 2>&1 &
pid=$!
sleep 1
if ! kill -0 "$pid" 2>/dev/null; then cat "$tmp/server.log"; exit 1; fi
"$REXX" "$ROOT/tests/test_negotiate_missing_h2.rex" "$tmp" "$tmp/cert.pem"
