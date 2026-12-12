#!/bin/sh
set -eu
: "${REXX:=rexx}"
: "${PORT:=18769}"
cd "$(dirname "$0")"
"$REXX" brandui.rex "$PORT" > "${TMPDIR:-/tmp}/brand-ui-preview-$$.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT HUP INT TERM
sleep 1
curl -fsS "http://127.0.0.1:$PORT/" | grep -q 'Create brand'
curl -fsS --data-urlencode 'name=Rasen Falcon' "http://127.0.0.1:$PORT/brand" | grep -q 'Rasen Falcon'
curl -fsS "http://127.0.0.1:$PORT/" | grep -q 'Rasen Falcon'
curl -fsS --data-urlencode 'name=<script>alert(1)</script>' "http://127.0.0.1:$PORT/brand" | grep -q '&lt;script&gt;'
if curl -fsS "http://127.0.0.1:$PORT/" | grep -q '<li><script>'; then echo "FAIL unsafe HTML"; exit 1; fi
status=$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$PORT/not-found")
[ "$status" = 404 ]
echo "PASS: ooRexx Brand UI preview GET, create, session state, HTML escaping, 404"
