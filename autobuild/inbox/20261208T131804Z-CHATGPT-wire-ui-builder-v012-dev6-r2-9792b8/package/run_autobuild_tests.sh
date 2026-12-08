#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
: "${ALCHEMY_REPO_ROOT:?Autobuild must supply ALCHEMY_REPO_ROOT}"
export ALCHEMY_OBJECTS_SRC="$ALCHEMY_REPO_ROOT/packages/alchemy_objects_v0.8/src"
export OOREXX_CRYPTO_SRC="$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.5/src"
test -f "$ALCHEMY_OBJECTS_SRC/AlchemyObject.cls"
test -f "$OOREXX_CRYPTO_SRC/crypto.cls"
printf '%s  %s\n' 98165b213ebe30a673451b12fd8074bd1e5f63315d8bbc24f0e24315d67dc6d0 "$OOREXX_CRYPTO_SRC/crypto.cls" | sha256sum -c --status
# Exact live Server 0.17.1 and JS dev6 are not accepted package trees on main.
# This is deliberately a CORE SOURCE-ADMISSION test, not the deployment gate.
unset WIRE_UI_SERVER_SRC QUEUE_FABRIC_SRC WUIB_GATEWAY_ROOT WUIB_JS_ROOT WIRE_UI_JS_SRC WUIB_REXX SSC_ROOT WUIB_TEST_ROLLUP WUIB_TEST_SERVER_ZIP WUIB_TEST_OOREXX_DEB WUIB_TEST_BROWSER WUIB_REQUIRE_ESTATE REXX_PATH
echo 'QUALIFICATION_SCOPE=BUILDER_CORE_AND_OFFLINE_WEB_ONLY'
"${OOREXX_HOME:-/usr/local}/bin/rexx" -v
bash "$ROOT/run_tests.sh"
echo 'PASS core source-admission gate; live estate admission remains distinct'
