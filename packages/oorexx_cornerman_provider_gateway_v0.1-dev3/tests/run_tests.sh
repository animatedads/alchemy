#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sha256sum -c tests/SEAL.sha256
rexx tests/route.rex
sha256sum -c tests/API-SEAL.sha256
rexx tests/api_reference.rex
sha256sum -c vendor/storage-zoning/SHA256SUMS
sha256sum -c tests/DISPATCH-SEAL.sha256
REXX_PATH="$PWD:$PWD/vendor/storage-zoning${REXX_PATH:+:$REXX_PATH}" rexx tests/dispatch.rex
