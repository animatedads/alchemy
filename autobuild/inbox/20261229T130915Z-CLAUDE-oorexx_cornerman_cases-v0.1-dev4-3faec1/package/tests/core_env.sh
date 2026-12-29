# core_env.sh -- the environment of the real core, for tests/run_core.sh and bin/try.sh. To be read with ".";
# needs rules (this package) and W (a folder to write in). ALCHEMY_REPO_ROOT names the repository;
# REXXSQL_LIB reuses a built librexxsql.so.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. The environment is Cornerman's own.
root="${ALCHEMY_REPO_ROOT:-$(cd "$rules/../.." && pwd)}"
P="$root/packages"
CM="$P/oorexx_cornerman_v0.1-dev44"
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
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src:$P/oorexx_work_load_units_v0.12/src"
export REXX_PATH="$P/oorexx_api_client_v0.4.1/src:$CM:$CM/tests:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$rules:$rules/tests:$P/relationship_case_v0.2/src:${EFFECTS_PLUGIN:-$P/oorexx_cornerman_effects_v0.1-dev3}:${MODELS:-$P}/legal_effect_v0.15/src:${MODELS:-$P}/reputation_effect_v0.3/src:$P/brand_interaction_effect_v0.6/src:$P/brand_intervention_effectiveness_v0.2/src:$P/brand_intervention_v0.2.2/src:$P/brand_journey_population_v0.3/src:$P/brand_journey_v0.1/src:${RULES_PLUGIN:-$P/oorexx_cornerman_rules_v0.1-dev25}:$P/oorexx_business_rules_v0.1-dev13"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
