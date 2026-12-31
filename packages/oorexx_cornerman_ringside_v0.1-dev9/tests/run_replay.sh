#!/bin/sh
# run_replay.sh - tests/replay.rex with the classes of the newest core.  Claude (Opus 5.6), 31 December 2026
H=$(cd "$(dirname "$0")/.." && pwd); P="${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT}/packages"; CM=${CORNERMAN_HOME:-$(ls -d "$P"/oorexx_cornerman_v0.1-dev* | sort -V | tail -1)}
R="$H/plugin/ringside:$CM:$P/oorexx_slam_sleeperhold_v0.3"
# the same folders as tests/run_cage.sh
for d in oorexx_spreadsheet_intentions/src oorexx_callback_auth/src oorexx_crypto_auth/src oorexx_https_server_v0.4.5/rexx \
  oorexx_api_client_v0.4.1/src alchemy_secured_dispatch_v0.1-dev6/src oorexx_access_roles_v0.1-dev3/src \
  oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning oorexx_cornerman_provider_gateway_v0.1-dev3 \
  oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_work_load_units_v0.12/src institutional_policy_v0.8/src \
  security_effect_v0.14/src wire_ui_server_v0.17/src oorexx_logging_v0.7/src oorexx_posix_v0.1-dev1/src \
  oorexx_posix_v0.1-dev1/src/providers oorexx_archive_v0.1-dev1/src oorexx_compress_v0.1-dev5/src oorexx_crypto_v0.8.5/src \
  oorexx_rexxsql_backend_v0.1.1/src oorexx_native_database_backends/src runtime_reference_v0.4/src \
  oorexx_foreign_runtime_v0.22.6/rexx oorexx_smtp_secure_stack_v0.1-dev7.8 oorexx_smtp_secure_stack_v0.1-dev7.8/src \
  oorexx_socket_provider/src oorexx_storage_fabric_v0.1-dev23/src oorexx_rasenfalcon_auth_roles_v0.1-dev2/src \
  oorexx_ldap_identity_v0.1-dev9/src oorexx_secret_broker_v0.2/src oorexx_ldap_identity_v0.1-dev9 oorexx_queue_fabric_v0.9-dev15/src \
  oorexx_rexxmas_connector_v0.1/src oorexx_rexxmas_connector_openssl_v0.1/src oorexx_cornerman_brand_v0.1-dev2/src brand_interaction_effect_v0.6/src
do R="$R:$P/$d"; done
REXX_PATH="$R${REXX_PATH:+:$REXX_PATH}"; LD_LIBRARY_PATH="$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; export REXX_PATH LD_LIBRARY_PATH; exec rexx "$H/tests/replay.rex"
