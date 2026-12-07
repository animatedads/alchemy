#!/usr/bin/env bash
set -euo pipefail
: "${ALCHEMY_REPO_ROOT:?accepted estate repository required}"
rexx "$ALCHEMY_REPO_ROOT/packages/alchemy_secured_dispatch_v0.1-dev6/tests/with_crypto_provider.rex" tests/test_secured_memory_reservation.rex
