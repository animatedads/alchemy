#!/bin/sh
# The transport's tests. REXX_PATH must name oorexx_web_url, the API Client, Compress and Foreign Runtime (see env.sh).
set -e
cd "$(dirname "$0")/.."
REXX="${REXX:-rexx}"; W=$(mktemp -d); trap 'kill $A $B 2>/dev/null; rm -rf "$W"' EXIT
openssl req -x509 -newkey rsa:2048 -keyout "$W/k" -out "$W/c" -days 2 -nodes -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
P=${TEST_PORT:-18791}; : > "$W/log"
python3 tests/site.py $P "$W/log" & A=$!
python3 tests/site.py $((P+1)) "$W/log2" "$W/c" "$W/k" & B=$!
sleep 1
WEB_TRANSPORT_CA_FILE="$W/c" "$REXX" tests/test_transport.rex $P $((P+1)) "$W/log"
