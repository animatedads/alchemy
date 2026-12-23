#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/tests/runtime_env.sh"
cd "$ROOT"
export TEST_ROOT="$ROOT"
: "${SOCKET_PROVIDER_SRC:?}" "${STORAGE_FABRIC_SRC:?}" "${FOREIGN_RUNTIME_ROOT:?}"
"${REXX_BIN:-rexx}" tests/test_internet_relay.rex
tests/native_dns_smoke.sh
tests/dkim_smoke.sh
tests/inbound_tls_smoke.sh
"${REXX_BIN:-rexx}" tests/test_mx_ingress_boundary.rex
SMTP_NATIVE_CONNECTOR=1 tests/outbound_starttls_smoke.sh
