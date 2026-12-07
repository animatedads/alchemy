#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${ESTATE_PACKAGES:?must point to accepted estate Git packages}"
P="$ESTATE_PACKAGES"
SD="$P/alchemy_secured_dispatch_v0.1-dev6"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cp -a "$ROOT/core/native" "$TMP/native"
REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
make -C "$TMP/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE"
export MF_NATIVE_BAG="$TMP/fabric.bin" MF_TEST_REGISTRY="$TMP/services.tsv"
export REXX_PATH="$ROOT/tests/fixtures:$ROOT/src:$ROOT/vendor/storage-zoning:$ROOT/core/src:$ROOT/vendor/service-descriptors/rexx:$SD/src"
for item in oorexx_access_roles_v0.1-dev3/src oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_crypto_v0.8.5/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx institutional_policy_v0.8/src security_effect_v0.14/src wire_ui_server_v0.17/src; do
  test -d "$P/$item"
  REXX_PATH="$REXX_PATH:$P/$item"
done
export LD_LIBRARY_PATH="$TMP/build:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native:${LD_LIBRARY_PATH:-}"
"${REXX_BIN:-rexx}" "$SD/tests/with_crypto_provider.rex" "$ROOT/tests/test_secured_page_read.rex"
export MF_NATIVE_BAG="$TMP/fabric2.bin" MF_TEST_REGISTRY="$TMP/services2.tsv"
MF_ROLE_SMOKE=1 "${REXX_BIN:-rexx}" "$ROOT/tests/test_secured_page_read.rex"
