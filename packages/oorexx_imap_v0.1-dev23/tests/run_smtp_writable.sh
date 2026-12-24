#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export IMAP_SMTP_TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$IMAP_SMTP_TEST_ROOT"' EXIT
rexx tests/test_smtp_writable_provider.rex
