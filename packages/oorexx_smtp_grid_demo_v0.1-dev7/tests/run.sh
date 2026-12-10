#!/usr/bin/env bash
set -euo pipefail
ROOT="${SMTP_ROOT:?}"
source "$ROOT/tests/runtime_env.sh"
: "${SECURED_DISPATCH_ROOT:?}" "${DEMO_ROOT:?}" "${CORNERMAN_ROOT:?}"
REXX_BIN="${REXX_BIN:-rexx}"
# Verify exact entry points before creating any fixtures or binding sockets.
launcher="$SECURED_DISPATCH_ROOT/tests/with_crypto_provider.rex"
peer="$CORNERMAN_ROOT/tests/mail_mx_fixture.rex"
for f in "$launcher" "$peer" "$DEMO_ROOT/tests/provision.rex" "$DEMO_ROOT/tests/grid_mail_demo.rex" "$DEMO_ROOT/tests/peer.rex" "$DEMO_ROOT/tests/verify_capture.rex"; do
  test -f "$f" || { echo "Missing test entry: $f" >&2; exit 2; }
done
umask 077
WORK="$(mktemp -d)"
pid=
stop_peer() {
  if [ -z "$pid" ]; then return; fi
  # Owned test service, not an estate listener. Bound teardown.
  kill -TERM "$pid" 2>/dev/null || true
  for _ in $(seq 1 20); do kill -0 "$pid" 2>/dev/null || break; sleep .05; done
  if kill -0 "$pid" 2>/dev/null; then
    echo 'PEER_TEST_PROCESS_FORCE_STOP (graceful shutdown not qualified)'
    kill -KILL "$pid" 2>/dev/null || true
  fi
  wait "$pid" 2>/dev/null || true
  pid=
}
cleanup(){ stop_peer; rm -rf "$WORK"; }
trap cleanup EXIT
export SMTP_FIXTURE_ROOT="$WORK" SMTP_TEST_TMP="$WORK/store"
export SMTP_SECURED_CA="$WORK/ca.pem" SMTP_TEST_CA="$WORK/ca.pem"
export SMTP_SECURED_SIGNED="$WORK/signed.eml" SMTP_SECURED_DKIM_TEST_KEY="$WORK/dkim.key"
cd "$ROOT"
"$REXX_BIN" "$DEMO_ROOT/tests/provision.rex"
read -r SMTP_TEST_PORT < "$WORK/port"
[[ "$SMTP_TEST_PORT" =~ ^[0-9]+$ ]] && (( SMTP_TEST_PORT >= 31000 && SMTP_TEST_PORT <= 33999 ))
export SMTP_TEST_PORT
"$REXX_BIN" "$DEMO_ROOT/tests/peer.rex" "$peer" "$WORK/ready $WORK/peer.pem $WORK/peer.key $RF_SMTP_BRIDGE_DIR $SMTP_TEST_PORT $WORK/capture.eml 0" >"$WORK/peer.log" 2>&1 &
pid=$!
for _ in $(seq 1 100); do [ -s "$WORK/ready" ] && break; kill -0 "$pid" 2>/dev/null || break; sleep .05; done
if [ ! -s "$WORK/ready" ]; then cat "$WORK/peer.log"; exit 1; fi
"$REXX_BIN" "$launcher" "$DEMO_ROOT/tests/grid_mail_demo.rex"
# The receiving SMTP service is resident (sessions=0); do not wait for
# a permanent listener to exit. DATA success implies capture was closed.
test -s "$WORK/capture.eml" || { echo 'FAIL independent peer capture missing'; cat "$WORK/peer.log"; exit 1; }
"$REXX_BIN" "$DEMO_ROOT/tests/verify_capture.rex"
cat "$WORK/peer.log"
echo 'Stopping owned resident loopback fixture; graceful TLS/service shutdown is a separate qualification gate'
stop_peer
echo 'SMTP_GRID_QUALIFICATION PASS'
