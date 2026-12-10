#!/usr/bin/env bash
set -euo pipefail
ROOT="${SMTP_ROOT:?}"
source "$ROOT/tests/runtime_env.sh"
: "${SECURED_DISPATCH_ROOT:?}" "${DEMO_ROOT:?}" "${CORNERMAN_ROOT:?}"
REXX_BIN="${REXX_BIN:-rexx}"
# Verify exact entry points before creating any fixtures or binding sockets.
launcher="$SECURED_DISPATCH_ROOT/tests/with_crypto_provider.rex"
peer="$DEMO_ROOT/tests/counting_peer.rex"
for f in "$launcher" "$peer" "$DEMO_ROOT/tests/provision.rex" "$DEMO_ROOT/tests/mi_crash.rex" "$DEMO_ROOT/tests/crash_controller.rex" "$DEMO_ROOT/tests/crash_mail_server.rex" "$DEMO_ROOT/tests/crash_mail_client.rex" "$DEMO_ROOT/tests/peer.rex" "$DEMO_ROOT/tests/verify_capture.rex"; do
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
cd "$ROOT"
# Build native XTP in scratch, not in the accepted package or an MI.
: "${XTP_ROOT:?}" "${GRID_ROOT:?}" "${PLANNER_ROOT:?}"
export GRID_REXX="$(command -v "$REXX_BIN")"
cp -a "$XTP_ROOT" "$WORK/xtp"
make -s -C "$WORK/xtp" -j2 OPERATIONAL_PLANNER_DIR="$PLANNER_ROOT" REXX_BIN="$GRID_REXX" native
make -s -C "$WORK/xtp" OPERATIONAL_PLANNER_DIR="$PLANNER_ROOT" REXX_BIN="$GRID_REXX" bin/xtp-admin
test -s "$WORK/xtp/lib/liboorexx_xtp_native.so"
export LD_LIBRARY_PATH="$WORK/xtp/lib:$LD_LIBRARY_PATH"
export REXX_PATH="$GRID_ROOT/src:$XTP_ROOT/rexx:$REXX_PATH"
for phase in PENDING REMOTE_ACCEPTED LOCAL_COMMIT; do
  echo "==== SMTP MI CRASH $phase ===="
  CASE="$WORK/$phase"; mkdir "$CASE"
  export SMTP_CRASH_PHASE="$phase"
  export SMTP_FIXTURE_ROOT="$CASE" SMTP_TEST_TMP="$CASE/store"
  export SMTP_SECURED_CA="$CASE/ca.pem" SMTP_TEST_CA="$CASE/ca.pem"
  export SMTP_SECURED_SIGNED="$CASE/signed.eml" SMTP_SECURED_DKIM_TEST_KEY="$CASE/dkim.key"
  "$REXX_BIN" "$DEMO_ROOT/tests/provision.rex"
  read -r SMTP_TEST_PORT < "$CASE/port"
  [[ "$SMTP_TEST_PORT" =~ ^[0-9]+$ ]] && (( SMTP_TEST_PORT >= 31000 && SMTP_TEST_PORT <= 33999 ))
  export SMTP_TEST_PORT XTP_ROUTE_FILE="$CASE/routes.tsv"
  "$WORK/xtp/bin/xtp-admin" route add MAILMI --layer 4 --carrier udp --to "127.0.0.1:$((56000 + RANDOM % 400))" >/dev/null
  "$REXX_BIN" "$DEMO_ROOT/tests/provision_xtp_keys.rex"
  "$REXX_BIN" "$DEMO_ROOT/tests/peer.rex" "$peer" "$CASE/ready $CASE/peer.pem $CASE/peer.key $RF_SMTP_BRIDGE_DIR $SMTP_TEST_PORT $CASE/capture.eml 0" >"$CASE/peer.log" 2>&1 &
  pid=$!
  for _ in $(seq 1 100); do [ -s "$CASE/ready" ] && break; kill -0 "$pid" 2>/dev/null || break; sleep .05; done
  if [ ! -s "$CASE/ready" ]; then cat "$CASE/peer.log"; exit 1; fi
  rc=0
  "$REXX_BIN" "$DEMO_ROOT/tests/crash_controller.rex" || rc=$?
  for n in MI-SMTP.1 MI-APP.1 MI-SMTP.2; do
    if [ -f "$CASE/grid/$n.log" ]; then echo "---- $n ----"; cat "$CASE/grid/$n.log"; fi
  done
  [ "$rc" -eq 0 ] || exit "$rc"
  grep -Fq "SMTP_MI_CRASH_RECOVERED $phase " "$CASE/grid/MI-SMTP.2.log"
  grep -Fq "ACTUAL_SMTP_CRASH_BARRIER $phase " "$CASE/grid/MI-SMTP.1.log"
  [ "$(grep -c '^ACCEPTED$' "$CASE/capture.eml.receipts")" -eq 1 ]
  "$REXX_BIN" "$DEMO_ROOT/tests/verify_capture.rex"
  cat "$CASE/peer.log"
  stop_peer
done
echo 'SMTP_MI_CRASH_QUALIFICATION PASS: three actual process faults, one external acceptance per scenario'
