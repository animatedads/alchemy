#!/bin/sh
# The browser's tests: first with no transport at all, then with one.
set -e
cd "$(dirname "$0")/.."
REXX="${REXX:-rexx}"; W=$(mktemp -d); trap 'kill $A $B $C 2>/dev/null; rm -rf "$W"' EXIT
"$REXX" tests/test_browser.rex
"${REXX:-rexx}" tests/test_prepared.rex
"$REXX" tests/test_parser.rex
"$REXX" tests/test_styles.rex
"$REXX" tests/test_waiting.rex
"$REXX" tests/test_elements.rex
"$REXX" tests/test_gaps.rex
"$REXX" tests/test_names.rex
"$REXX" tests/test_sheets.rex
"$REXX" tests/test_controls.rex
"$REXX" tests/test_dom.rex
"$REXX" tests/test_added.rex
"$REXX" tests/test_person.rex
sh tests/test_end.sh
(cd examples/site && exec python3 -m http.server 8792 --bind 127.0.0.1 >/dev/null 2>&1) & A=$!
openssl req -x509 -newkey rsa:2048 -keyout "$W/k" -out "$W/c" -days 2 -nodes -subj /CN=localhost -addext subjectAltName=DNS:localhost >/dev/null 2>&1
(cd examples/site && exec python3 -c "import http.server,ssl,sys; c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[1],sys.argv[2]); s=http.server.HTTPServer(('127.0.0.1',8793),http.server.SimpleHTTPRequestHandler); s.socket=c.wrap_socket(s.socket,server_side=True); s.serve_forever()" "$W/c" "$W/k" >/dev/null 2>&1) & B=$!
python3 tests/echo_server.py >/dev/null 2>&1 & C=$!
sleep 1
WEB_TRANSPORT_CA_FILE="$W/c" "$REXX" tests/test_http.rex
