#!/bin/sh
# Qualification only; not an MI runtime dependency.
set -eu
cd "$(dirname "$0")/.."
: "${ALCHEMY_REPO_ROOT:?accepted estate checkout required}"
P="$ALCHEMY_REPO_ROOT/packages"
export REXX_PATH="$PWD/src:$P/oorexx_diplomacy_v0.1-dev7r1/src:$P/oorexx_api_client_v0.4.1/src:$P/oorexx_secret_broker_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.5/src:$P/oorexx_logging_v0.7/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:${REXX_PATH:-}"
export LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:${LD_LIBRARY_PATH:-}:/usr/local/lib:/usr/lib"
rexx tests/mi-transport.rex
