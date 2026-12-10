#!/usr/bin/env bash
# No mutation of dependency package source trees or use of stale REXX_PATH.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ALCHEMY_REPO_ROOT:?Autobuild must supply repository root}"
P="$ALCHEMY_REPO_ROOT/packages"
: "${OOREXX_ROOT:=/usr/local}"
export SIP_CRYPTO_BACKEND=native
export PATH="$OOREXX_ROOT/bin:$PATH"
export REXX="$OOREXX_ROOT/bin/rexx"
test -x "$REXX"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/rtp" "$work/sip"
cp -a "$P/oorexx_rtp_v0.1-dev8/native" "$P/oorexx_rtp_v0.1-dev8/Makefile" "$work/rtp/"
cp -a "$ROOT/native" "$ROOT/Makefile" "$work/sip/"
make -C "$work/rtp" OOREXX_ROOT="$OOREXX_ROOT"
make -C "$work/sip" OOREXX_ROOT="$OOREXX_ROOT"
export LD_LIBRARY_PATH="$work/sip/build:$work/rtp/build:$OOREXX_ROOT/lib:$P/oorexx_foreign_runtime_v0.22.6/build"
export REXX_PATH="$ROOT/src:$P/oorexx_rtp_v0.1-dev8/src:$P/oorexx_socket_provider/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.5/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_instrumentation_mesh/src:$ROOT/tests/logging_stub:$OOREXX_ROOT/bin:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_access_permissions_v0.2/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src:$P/wire_ui_server_v0.17/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning"
"$REXX" -v
cd "$ROOT/tests"
"$REXX" service_lifecycle_probe.rex
for test in twinkle_register_fixture.rex twinkle_options_fixture.rex ldap_credential_provider_probe.rex logging_auth_trace_probe.rex registration_inspector_probe.rex logging_observability_probe.rex peer_lifecycle_probe.rex transaction_retransmit_probe.rex invite_ack_timer_probe.rex; do
  "$REXX" "$test"
done
"$REXX" with_crypto_provider.rex estate_auth_wire_probe.rex
python3 authenticated_dialog_probe.py
python3 ldap_credential_provider_shape_probe.py
python3 outbound_call_shape_probe.py
for backend in native foreign crypto; do
  export SIP_CRYPTO_BACKEND=$backend
  echo "== SIP crypto backend $backend =="
  "$REXX" crypto_acceleration_probe.rex "$backend"
  python3 crypto_wire_probe.py
  "$REXX" "$ROOT/examples/accelerated_start.rex" "$ROOT/tests/zonal_auth_wire_probe.rex"
  python3 estate_launcher_probe.py
  python3 pcm_stream_probe.py
  if [[ $backend != native ]]; then
    "$REXX" crypto_failure_probe.rex "$backend"
    "$REXX" crypto_threads_probe.rex "$backend"
    "$REXX" "$ROOT/examples/accelerated_start.rex" "$ROOT/tests/transaction_retransmit_probe.rex"
    "$REXX" "$ROOT/examples/accelerated_start.rex" "$ROOT/tests/with_crypto_provider.rex" "$ROOT/tests/estate_auth_wire_probe.rex"
    python3 authenticated_dialog_probe.py
  fi
done
echo "== Accepted Speech dev13 cross-package compatibility =="
SIP_ROOT="$ROOT" RTP_ROOT="$P/oorexx_rtp_v0.1-dev8" RTP_LIB="$work/rtp/build" SOCKET_PROVIDER_ROOT="$P/oorexx_socket_provider" bash "$P/oorexx_speech/tools/run_sip_rtp_interop.sh"
REXX_PATH="$P/oorexx_speech/src:$REXX_PATH" "$REXX" "$ROOT/tests/speech_adapter_probe.rex"
echo "PASS SIP dev22 Autobuild gate"
