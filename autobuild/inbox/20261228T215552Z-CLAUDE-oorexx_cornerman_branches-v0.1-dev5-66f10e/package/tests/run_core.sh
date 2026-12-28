#!/bin/sh
# sh run_core.sh WORKDIR     the plugin in the real Cornerman core; CORE=dev44 names another core than dev43.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 December 2026; paths as in the Teach plugin's run_core.sh.
set -eu
plug=$(cd "$(dirname "$0")/.." && pwd)
W="$1"; mkdir -p "$W"
root="${ALCHEMY_REPO_ROOT:-$(cd "$plug/../.." && pwd)}"
P="$root/packages"
CM="$P/oorexx_cornerman_v0.1-${CORE:-dev43}"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
SMTPKIT="$SMTP:$SMTP/src:$P/oorexx_socket_provider/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/oorexx_queue_fabric_v0.9-dev15/src"
export RF_SMTP_BRIDGE_DIR="${RF_SMTP_BRIDGE_DIR:-$SMTP/bridge}"
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/oorexx_api_client_v0.4.1/src:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_work_load_units_v0.12/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src"
export REXX_PATH="$CM:$plug:$CM/tests:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$plug"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
cd "$CM"
rm -rf "$W/pb"; mkdir -p "$W/pb"
rexx tests/with_crypto.rex "$plug/tests/unit_core.rex" "$W/pb" "$HOLD" "$BRIDGE" "$plug" "$CM" > "$W/core.out" 2>&1 || true
grep -E "^PB|^BE|UNEXPECTED|rror" "$W/core.out" || tail -20 "$W/core.out"
n=$(grep -c -E '^(PB|BE)(0[1-9]|1[01])[abcd]? PASS$' "$W/core.out" || true)
[ "$n" -eq 25 ] || { echo "unit_core: $n of 25 PASS"; exit 1; }
if grep -q UNEXPECTED "$W/core.out"; then echo "unit_core: a call was refused that should not be"; exit 1; fi
echo "unit_core: 25 PASS, core ${CORE:-dev43}"
