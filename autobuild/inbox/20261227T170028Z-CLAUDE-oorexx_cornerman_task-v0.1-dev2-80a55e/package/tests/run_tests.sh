#!/bin/sh
# run_tests.sh - Architecture: Tom Dyer.  Code: Claude (Opus 5.6); the kit is that of oorexx_cornerman_bench's run_cornerman.sh.
# Cornerman, the bench in its own process and the C interpreter, called over MCP and HTTPS.  Needs ALCHEMY_REPO_ROOT, curl, openssl.
#   sh tests/run_tests.sh                          the places are in the bench's process
#   sh tests/run_tests.sh FILE.cls CLASS WORDS     other places, such as: BenchUmiTestPlaces.cls BenchUmiTestPlaces 2 64 /tmp/x
# REXXSQL_LIB names a folder with librexxsql.so; without it the library is built.  KEEP=1 keeps the work folder.
here=$(cd "$(dirname "$0")/.." && pwd); P="$ALCHEMY_REPO_ROOT/packages"
CM="$P/oorexx_cornerman_v0.1-dev43"; CRYPTO="$P/oorexx_crypto_v0.8.5"; HOLD="$P/oorexx_slam_sleeperhold_v0.3"
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
: "${BENCH_C:=$P/oorexx_rexxmas_c_interpreter_v0.26}"
: "${BENCH_CPP:=$P/oorexx_rexxmas_cpp_v38.5}"
: "${BENCH_OBJC:=$P/oorexx_objc_interpreter_v0.6}"
: "${BENCH_ASM:=$P/oorexx_asm_machine_v0.1-dev30}"
export BENCH_ASM
W=$(mktemp -d); if [ -n "$KEEP" ]; then echo "work $W"; else trap 'rm -rf "$W"' EXIT; fi
if [ -z "$REXXSQL_LIB" ]; then
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" > "$W/sql.out" 2>&1 || { tail -5 "$W/sql.out"; echo "FAIL librexxsql"; exit 1; }
  REXXSQL_LIB="$W/lib"
fi
BENCH="$P/oorexx_cornerman_bench_v0.1-dev7"; ENGINE="$P/oorexx_cornerman_task_slam_v0.1-dev6"
mkdir "$W/plugins"; cp -r "$BENCH/plugin/bench" "$here/plugin/task" "$W/plugins/"
mkdir "$W/old"; cp -r "$BENCH/plugin/bench" "$P/oorexx_cornerman_task_v0.1-dev1/plugin/task" "$W/old/"      # TD08: a task sealed by the version before
R="$W/plugins/task:$ENGINE:$P/oorexx_cornerman_branches_plan_v0.1-dev1:$BENCH/src:$BENCH/own:$BENCH/tests:$CM:$CM/tests:$HOLD:$BENCH_C/src:$BENCH_CPP/src:$BENCH_ASM/src:$BENCH_OBJC:$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1/src"
for d in oorexx_spreadsheet_intentions/src oorexx_callback_auth/src oorexx_crypto_auth/src oorexx_https_server_v0.4.5/rexx \
  oorexx_api_client_v0.4.1/src alchemy_secured_dispatch_v0.1-dev6/src oorexx_access_roles_v0.1-dev3/src \
  oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning oorexx_cornerman_provider_gateway_v0.1-dev3 \
  oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_work_load_units_v0.12/src institutional_policy_v0.8/src \
  security_effect_v0.14/src wire_ui_server_v0.17/src oorexx_logging_v0.7/src oorexx_posix_v0.1-dev1/src \
  oorexx_posix_v0.1-dev1/src/providers oorexx_archive_v0.1-dev1/src oorexx_compress_v0.1-dev5/src oorexx_crypto_v0.8.5/src \
  oorexx_rexxsql_backend_v0.1.1/src oorexx_native_database_backends/src runtime_reference_v0.4/src \
  oorexx_foreign_runtime_v0.22.6/rexx oorexx_smtp_secure_stack_v0.1-dev7.8 oorexx_smtp_secure_stack_v0.1-dev7.8/src \
  oorexx_socket_provider/src oorexx_storage_fabric_v0.1-dev23/src oorexx_rasenfalcon_auth_roles_v0.1-dev2/src \
  oorexx_ldap_identity_v0.1-dev9/src oorexx_secret_broker_v0.2/src oorexx_ldap_identity_v0.1-dev9 oorexx_queue_fabric_v0.9-dev15/src
do
  [ -d "$P/$d" ] || { echo "FAIL $P/$d is not there"; exit 2; }
  R="$R:$P/$d"
done
export REXX_PATH="$R${MORE_REXX_PATH:+:$MORE_REXX_PATH}"
export LD_LIBRARY_PATH="$REXXSQL_LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$CRYPTO/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export RF_SMTP_BRIDGE_DIR="$SMTP/bridge"
cd "$CM" || exit 2
rexx tests/with_crypto.rex "$here/tests/test_task.rex" "$W" "$HOLD" "$CRYPTO/native/openssl_direct.bridge.json" "$CM" "$here" "$W/plugins" "$ENGINE" "$@" > "$W/out" 2>&1
grep -v "^OOREXX_HTTPS_READY\|^GUARD\|^crypto provider" "$W/out"
mkdir "$W/d"
rexx tests/with_crypto.rex "$here/tests/test_driver.rex" "$W/d" "$HOLD" "$CRYPTO/native/openssl_direct.bridge.json" "$CM" "$here" "$W/plugins" "$W/old" "$@" > "$W/out2" 2>&1
grep -v "^OOREXX_HTTPS_READY\|^GUARD\|^crypto provider" "$W/out2"
for id in $(grep -oE "^TD[0-9]{2}" "$here/tests/driver/expected.txt" | grep -v TD09); do grep -q "^$id PASS" "$W/out2" || { echo "MISSING $id"; echo x >> "$W/missing"; }; done
(cd "$here/tests/driver" && sha256sum -c SEAL.sha256 > /dev/null) || { echo "FAIL the seal"; echo x >> "$W/missing"; }
for id in $(grep -oE "^TK[0-9]{2}" "$here/tests/expected.txt"; grep -oE "^TK[0-9]{2} " "$here/tests/addendum1.txt"); do grep -q "^$id PASS" "$W/out" || { echo "MISSING $id"; echo x >> "$W/missing"; }; done
if grep -q "^FAILS 0$" "$W/out" && grep -q "^FAILS 0$" "$W/out2" && [ ! -e "$W/missing" ]; then echo "TD09 PASS"; echo ALL PASS; else echo SOME FAILED; exit 1; fi
