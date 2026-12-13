#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
REPO_ROOT="${REPO_ROOT:-${ALCHEMY_REPO_ROOT:-}}"
: "${REPO_ROOT:?set REPO_ROOT to an actual Alchemy checkout}"
Z="$REPO_ROOT/packages/oorexx_storage_fabric_v0.1-dev24-zoning2/src"
[ -f "$Z/StorageZoning.cls" ] || { echo 'BLOCKED: accepted StorageZoning unavailable' >&2; exit 2; }
export REXX_PATH="$PWD:$Z${REXX_PATH:+:$REXX_PATH}"
"${REXX_BIN:-rexx}" tests/test_zone_review.rex
exec "${REXX_BIN:-rexx}" tests/test_review_session.rex
