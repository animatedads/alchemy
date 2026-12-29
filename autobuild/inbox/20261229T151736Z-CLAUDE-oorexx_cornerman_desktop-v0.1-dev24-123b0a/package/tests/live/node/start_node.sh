#!/bin/sh
# Starts a real Cornerman core dev36 with the rules plugin on 127.0.0.1:PORT and returns when it answers.
# The environment is that of the rules plugin's own tests/run_core.sh.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 December 2026.
# sh start_node.sh WORK RULESPKG PORT [NORULES|RULES] [MONTHLY]     stop it with: touch WORK/stop
set -eu
node=$(cd "$(dirname "$0")" && pwd)
W="$1"; rules="$2"; PORT="$3"; MODE="${4:-RULES}"; PLAN="${5:-2000}"
rm -rf "$W"; mkdir -p "$W"
unset JAVA_TOOL_OPTIONS HTTPS_PROXY https_proxy || true
root="${ALCHEMY_REPO_ROOT:-$(cd "$node/../../../.." && pwd)}"
P="$root/packages"
CM="$P/${CORE:-oorexx_cornerman_v0.1-dev36}"
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
QF=oorexx_queue_fabric_v0.9-dev6; [ "${CM##*-dev}" -ge 38 ] && QF=oorexx_queue_fabric_v0.9-dev15      # core dev38 took a newer one
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
SMTPKIT="$SMTP:$SMTP/src:$P/oorexx_socket_provider/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/$QF/src"
export RF_SMTP_BRIDGE_DIR="${RF_SMTP_BRIDGE_DIR:-$SMTP/bridge}"
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src:$P/oorexx_work_load_units_v0.12/src"
if [ -n "${TASKPKG:-}" ]; then      # the plugin task (Cornerman chat, engine ChatGPT) and the bench (Bench chat); TASKPKG and BENCHPKG name the packages
  C="$P/oorexx_rexxmas_c_interpreter_v0.26"
  TASKPATH="$TASKPKG/plugin/task:$P/oorexx_cornerman_task_slam_v0.1-dev6:$P/oorexx_cornerman_branches_plan_v0.1-dev1:$BENCHPKG/src:$BENCHPKG/own:$C/src:$P/oorexx_rexxmas_cpp_v38.5/src:$P/oorexx_asm_machine_v0.1-dev30/src:$P/oorexx_objc_interpreter_v0.6:$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1/src"
  export BENCH_C="$C" BENCH_CPP="$P/oorexx_rexxmas_cpp_v38.5" BENCH_OBJC="$P/oorexx_objc_interpreter_v0.6" BENCH_ASM="$P/oorexx_asm_machine_v0.1-dev30"
fi
[ -z "${CAGEPKG:-}" ] || CAGEPATH="$CAGEPKG/src"      # the cage builder: its keeper is started by start_cage.sh
if [ -n "${MOREPKG:-}" ]; then      # the effect models of ChatGPT and the VAT rules, beside the rules plugin
  MOREPATH="$(echo $MOREPKG | tr ' ' ':'):$P/legal_effect_v0.15/src:$P/reputation_effect_v0.3/src:$P/brand_interaction_effect_v0.6/src:$P/brand_intervention_effectiveness_v0.2/src:$P/brand_intervention_v0.2.2/src:$P/brand_journey_population_v0.3/src:$P/brand_journey_v0.1/src:$P/relationship_case_v0.2/src"
fi
export REXX_PATH="$P/oorexx_api_client_v0.4.1/src:$CM:$CM/tests:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$rules${BRANCHESPKG:+:$BRANCHESPKG}${TASKPATH:+:$TASKPATH}:$P/oorexx_business_rules_v0.1-dev13${MOREPATH:+:$MOREPATH}${CAGEPATH:+:$CAGEPATH}"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
cd "$CM"
rexx tests/with_crypto.rex "$node/live_node.rex" "$W" "$HOLD" "$BRIDGE" "$rules" "$CM" "$PORT" "$MODE" "$PLAN" > "$W/node.out" 2>&1 &
echo $! > "$W/pid"
for i in $(seq 1 300); do [ -s "$W/ready" ] && { echo "NODE READY $PORT"; exit 0; }; kill -0 "$(cat "$W/pid")" 2>/dev/null || break; sleep 0.2; done
echo "NODE FAIL"; tail -20 "$W/node.out"; exit 1
