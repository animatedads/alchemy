#!/bin/sh
# try.sh -- the real Cornerman core with the rules plugin, on this computer only, and a prompt to try it.
#   sh bin/try.sh [FOLDER]     the folder must be new or empty; without one, a new one in /tmp
# Needs: ooRexx, curl, openssl and the repository of the estate (ALCHEMY_REPO_ROOT, or this package in its
# packages/). It reads nothing of a real node, listens on this computer only, and stops at quit.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24.
set -eu
rules=$(cd "$(dirname "$0")/.." && pwd)
root="${ALCHEMY_REPO_ROOT:-$(cd "$rules/../.." && pwd)}"
for x in oorexx_cornerman_v0.1-dev43 oorexx_business_rules_v0.1-dev13 oorexx_foreign_runtime_v0.22.6; do
  [ -d "$root/packages/$x" ] || { echo "not there: $root/packages/$x"; echo "Set ALCHEMY_REPO_ROOT to the folder of the repository, and pull it."; exit 1; }
done
for x in rexx curl openssl; do command -v $x >/dev/null || { echo "$x is not on this computer"; exit 1; }; done
if [ $# -gt 0 ]; then mkdir -p "$1"; W=$(cd "$1" && pwd); [ -z "$(ls -A "$W")" ] || { echo "$W is not empty"; exit 1; }; else W=$(mktemp -d /tmp/rules-try.XXXXXX); fi
chmod 700 "$W"; mkdir "$W/paste"; umask 077
# the certificates that this computer trusts, for calls to a provider of an LLM
TRY_CA="${SSL_CERT_FILE:-}"; for x in /etc/ssl/ca-bundle.pem /etc/ssl/certs/ca-certificates.crt /etc/pki/tls/certs/ca-bundle.crt /etc/ssl/cert.pem; do [ -n "$TRY_CA" ] || { [ -f "$x" ] && TRY_CA="$x"; } || true; done
export TRY_CA
USERPATH="${REXX_PATH:-}"; USERLIB="${LD_LIBRARY_PATH:-}"
echo "log: $W/server.log"; echo "starting the core ..."
. "$rules/tests/core_env.sh" > "$W/build.log" 2>&1
( cd "$CM" && exec rexx tests/with_crypto.rex "$rules/bin/try.rex" "$W/" "$HOLD" "$BRIDGE" "$rules" "$CM" ) > "$W/server.log" 2>&1 &
pid=$!
trap 'touch "$W/stop"; wait $pid 2>/dev/null || true; stty echo 2>/dev/null || true; rm -rf "$W/key" "$W/token" "$W/cookie" "$W/cookie2" "$W/env.sh" "$W/keys" "$W/tc" "$W/policies" "$W/tls.key" "$W/call.json" "$W"/web1.*; echo "stopped. What is left is in $W"' EXIT
trap 'exit 1' INT TERM
i=0
while [ ! -s "$W/token" ]; do
  if [ -s "$W/failed" ]; then cat "$W/failed"; exit 1; fi
  kill -0 $pid 2>/dev/null || { echo "the core stopped:"; tail -5 "$W/server.log"; exit 1; }
  i=$((i+1)); [ $i -lt 240 ] || { echo "the core did not start in two minutes:"; tail -5 "$W/server.log"; exit 1; }
  sleep 0.5
done
if [ -s "$W/failed" ]; then cat "$W/failed"; exit 1; fi
port=$(cat "$W/port")
( umask 077; cat > "$W/env.sh" <<EOT
export CORNERMAN_URL=https://localhost:$port
export CORNERMAN_KEY=$(cat "$W/key")
export SSL_CERT_FILE=$W/tls.crt NODE_EXTRA_CA_CERTS=$W/tls.crt CURL_CA_BUNDLE=$W/tls.crt
EOT
)
REXX_PATH="$rules:$USERPATH" LD_LIBRARY_PATH="$USERLIB" rexx "$rules/bin/try_prompt.rex" "$W"
