#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?set exact Alchemy checkout root}"
export REXX_PATH="$PWD/rexx:$ALCHEMY_REPO_ROOT/packages/wire_ui_server_v0.17/src:$ALCHEMY_REPO_ROOT/packages/alchemy_objects_v0.8/src:$ALCHEMY_REPO_ROOT/packages/oorexx_crypto_v0.8.6/src"
rexx tests/test_estate_bridge.rex
rexx tests/test_estate_bootstrap.rex
rexx tests/test_estate_collection.rex
rexx tests/test_estate_resources.rex
