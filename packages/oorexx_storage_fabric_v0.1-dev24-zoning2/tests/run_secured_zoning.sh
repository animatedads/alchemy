#!/usr/bin/env bash
# Estate-integrated qualification, using native cryptographic provider evidence.
set -euo pipefail
: "${ALCHEMY_PACKAGES:?Set ALCHEMY_PACKAGES to the estate packages directory}"
REXX_BIN="${REXX_BIN:-rexx}"
P="$(cd "$ALCHEMY_PACKAGES" && pwd)"
cd "$(dirname "$0")/.."
deps=(
  alchemy_secured_dispatch_v0.1-dev4/src
  oorexx_access_roles_v0.1-dev2/src
  oorexx_access_permissions_v0.2/src
  alchemy_objects_v0.8/src
  oorexx_crypto_v0.8.6/src
  runtime_reference_v0.4/src
  oorexx_foreign_runtime_v0.22.6/rexx
  institutional_policy_v0.8/src
  security_effect_v0.14/src
  security_effect_v0.14/integration
  wire_ui_server_v0.17/src
)
paths="$PWD/src"
for d in "${deps[@]}"; do
  test -d "$P/$d"
  paths="$paths:$P/$d"
done
export REXX_PATH="$paths${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$P/oorexx_crypto_v0.8.6/native:$P/oorexx_foreign_runtime_v0.22.6/build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$REXX_BIN" "$P/alchemy_secured_dispatch_v0.1-dev4/tests/with_crypto_provider.rex" "$PWD/tests/test_secured_zoning.rex"
