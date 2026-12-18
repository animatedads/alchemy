#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
: "${REPO_ROOT:?set REPO_ROOT to an actual Alchemy checkout}"
P="$REPO_ROOT/packages"
C="$P/oorexx_crypto_v0.8.6"
R="$P/runtime_reference_v0.4"
F="$P/oorexx_foreign_runtime_v0.22.6"
[ -f "$C/src/CryptoForeignRuntimeProvider.cls" ] && [ -f "$R/src/RuntimeImplementationReference.cls" ] && [ -f "$F/rexx/foreign.cls" ] || { echo 'BLOCKED: accepted crypto/runtime dependency closure unavailable' >&2; exit 2; }
export REXX_PATH="$PWD:$C/src:$R/src:$F/rexx${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$F/build:$C/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "${REXX_BIN:-rexx}" tests/test_estate_digest.rex
