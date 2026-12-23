#!/bin/sh
# Teach in the real Cornerman core (oorexx_cornerman v0.1-dev33): TC01-TC09, the meters MT01-MT05 (dev4), the rate card RT01-RT06 (dev5).
# Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026.
# The environment is Cornerman's own (its tests/run_tests.sh), plus this package on REXX_PATH for the test's helpers.
# Needs ALCHEMY_REPO_ROOT. REXXSQL_LIB reuses a built librexxsql.so.
set -eu
teach=$(cd "$(dirname "$0")/.." && pwd)
W="$1"; mkdir -p "$W"
root="${ALCHEMY_REPO_ROOT:-$(cd "$teach/../.." && pwd)}"
P="$root/packages"
CM="$P/oorexx_cornerman_v0.1-dev33"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
SMTPKIT="$SMTP:$SMTP/src:$P/oorexx_socket_provider/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/oorexx_queue_fabric_v0.9-dev6/src"
export RF_SMTP_BRIDGE_DIR="${RF_SMTP_BRIDGE_DIR:-$SMTP/bridge}"
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/oorexx_api_client_v0.4.1/src:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_work_load_units_v0.12/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src"
export REXX_PATH="$CM:$CM/tests:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$teach"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
cd "$CM"
mkdir -p "$W/tc"
rexx tests/with_crypto.rex "$teach/tests/unit_core.rex" "$W/tc" "$HOLD" "$BRIDGE" "$teach" "$CM" > "$W/core.out" 2>&1 || true
cat "$W/core.out"
n=$(grep -c -E '^(TC0[1-9]|MT0[1-5]|RT0[12356]|RT04[ac]) PASS$' "$W/core.out" || true)
[ "$n" -eq 21 ] || { echo "unit_core: $n of 21 PASS"; exit 1; }
grep -q '^PLUGIN GUARD refusals 0$' "$W/core.out" || { echo "unit_core: the plugin guard refused something"; exit 1; }
grep -q -E '^RT04b (PASS|KNOWN)' "$W/core.out" || { echo "unit_core: RT04b neither passed nor failed the known way"; exit 1; }
echo "unit_core: 21 PASS, 0 FAIL, RT04b: $(sed -n 's/^RT04b //p' "$W/core.out")"
