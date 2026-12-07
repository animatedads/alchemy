#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Paths are controlled by the estate integration manifest, not the client.
if [[ -z "${IMAP_TLS_BRIDGE:-}" ]]; then
  IMAP_TLS_BRIDGE="$(dirname "$(dirname "$PWD")")/packages/oorexx_smtp_secure_stack_v0.1-dev7.7/bridge"
fi
export IMAP_TLS_BRIDGE
python3 tests/test_imaps_listener.py
