#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ESTATE_PACKAGES:?must point to accepted estate Git packages}"
P="$ESTATE_PACKAGES"
SD="$P/alchemy_secured_dispatch_v0.1-dev5"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
BASE="$ROOT/src:$ROOT/vendor/storage-zoning:$ROOT/core/src:$ROOT/vendor/service-descriptors/rexx"
for item in oorexx_access_roles_v0.1-dev3/src oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_crypto_v0.8.5/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx institutional_policy_v0.8/src security_effect_v0.14/src wire_ui_server_v0.17/src; do
  test -d "$P/$item"
  BASE="$BASE:$P/$item"
done
export REXX_PATH="$BASE:$SD/src"
"${REXX_BIN:-rexx}" "$ROOT/tests/test_dispatch_dev5_digest.rex" accepted
# Proposed repair is confined to a private temporary copy, never a deployed fork.
cp -a "$SD/src" "$TMP/src"
patch --batch --forward "$TMP/src/AuthorizationZones.cls" "$ROOT/compat/authorization-dev5-memory-digest.patch"
export REXX_PATH="$BASE:$TMP/src"
"${REXX_BIN:-rexx}" "$ROOT/tests/test_dispatch_dev5_digest.rex" proposed
