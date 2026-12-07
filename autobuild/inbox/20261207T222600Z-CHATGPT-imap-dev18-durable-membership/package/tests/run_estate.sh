#!/usr/bin/env bash
# All paths supplied by integration.json; do not fall back to a login shell.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEMP_ROOT"' EXIT
cd "$ROOT"
for t in test_socket_provider_server test_adapter_load test_storage_projection test_logging_adapter test_instrumentation_adapter test_instrumentation_idle; do
  rexx "tests/$t.rex"
done
rexx tests/test_storage_adapter.rex "$TEMP_ROOT/storage.bin"
rexx tests/test_nosql_index.rex "$TEMP_ROOT/nosql"
