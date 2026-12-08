#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
: "${ALCHEMY_REPO_ROOT:?Autobuild must supply ALCHEMY_REPO_ROOT}"
: "${OOREXX_HOME:=/usr/local}"
P="$ALCHEMY_REPO_ROOT/packages"
S="$P/alchemy_secured_dispatch_v0.1-dev6"
F="$P/oorexx_foreign_runtime_v0.22.6"
C="$P/oorexx_crypto_v0.8.5"
# Only this pinned estate closure. Do not silently use another edition.
paths=("$ROOT/src" "$ROOT/examples" "$ROOT/integration" "$S/src"
  "$P/oorexx_access_roles_v0.1-dev3/src" "$P/oorexx_access_permissions_v0.2/src"
  "$P/alchemy_objects_v0.8/src" "$C/src" "$P/runtime_reference_v0.4/src"
  "$F/rexx" "$P/institutional_policy_v0.8/src" "$P/security_effect_v0.14/src"
  "$P/wire_ui_server_v0.17/src" "$P/oorexx_queue_fabric_v0.9-dev6/src"
  "$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning"
  "$P/oorexx_memory_fabric_xtp_candidate8/src" "$P/oorexx_memory_fabric_xtp_candidate8/core/src"
  "$OOREXX_HOME/bin")
for path in "${paths[@]}"; do test -d "$path"; done
printf -v joined '%s:' "${paths[@]}"
export REXX_PATH="${joined%:}"
export PATH="$OOREXX_HOME/bin:$PATH"
export LD_LIBRARY_PATH="$F/build:$C/native:$OOREXX_HOME/lib"
export RF_BENCH=0
test -f "$F/build/libforeign_runtime.so"
test -f "$C/native/libcrypto_compat.so"
echo 'QUALIFICATION_SCOPE=PRIVATE_SECURED_AUTHORING_FIXTURE_NOT_FIELD_DEPLOYMENT'
cd "$ROOT"
# Native provider must demonstrate actual execution, never silently fallback.
rexx "$S/tests/with_crypto_provider.rex" tests/test_builder_secured_authoring.rex
# Separate pure ooRexx process for correctness parity.
rexx tests/test_builder_secured_authoring.rex
echo 'PASS secured authoring native and fallback fixture'
