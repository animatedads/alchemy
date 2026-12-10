#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?Autobuild source Git root required}"
here=$(cd "$(dirname "$0")/.." && pwd)
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export MININOTES_DB_BACKEND=file
export MININOTES_DB_ROOT="$root/store"
cd "$here"
rexx "$ALCHEMY_REPO_ROOT/packages/alchemy_secured_dispatch_v0.1-dev6/tests/with_crypto_provider.rex" tests/test_estate_service.rex
export MININOTES_DB_ROOT="$root/ldap"
rexx "$ALCHEMY_REPO_ROOT/packages/alchemy_secured_dispatch_v0.1-dev6/tests/with_crypto_provider.rex" tests/test_rfauthentication_service.rex
