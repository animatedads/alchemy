#!/bin/sh
# run_core.sh WORKDIR - Ringside's plugin in the REAL Cornerman core, with the REAL browser plugin in a process of its own,
# the browser host and a small machine for each account, against tests/shop.py.
# This is the browser plugin's tests/run_core.sh in its "own" mode (Claude (Opus 5.6), 23 Dec 2026), with Ringside put beside it.
# Architecture: Tom Dyer.  Changes for Ringside: Claude (Fable 5.2), 30 Dec 2026.
# It needs ALCHEMY_REPO_ROOT, and BROWSER_HOME (the folder oorexx_browser_v...) with its env.sh sourced.
# The browser plugin in the real Cornerman core, with the browser host beside it.
set -eu
mine=$(cd "$(dirname "$0")/.." && pwd)
me=$(ls -d "$BROWSER_HOME"/oorexx_cornerman_browser_v* | sort -V | tail -1)
W="$1"; RULES="$W/rules.txt"
unit=unit_ringside; ids=RP; want=${RP_WANT:-18}; PLUG="$me/plugin_own_mi"; DATA="$W/node/host/state/plugins_data"; MODE=umi
rm -rf "$W/node" "$W/spool"; mkdir -p "$W/node" "$W/spool"
root="$ALCHEMY_REPO_ROOT"
SITE="$mine/tests/shop.py"
# dev8 (RP21, RP22): the shop takes a free port and says which, so two runs do not meet
: > "$W/site.log"; python3 "$SITE" "${TEST_PORT:-0}" "$W/site.log" > "$W/site.port" 2> "$W/site.err" & S=$!
i=0; while [ ! -s "$W/site.port" ] && kill -0 $S 2>/dev/null && [ $i -lt 100 ]; do sleep 0.1; i=$((i+1)); done
PORT=$(cat "$W/site.port"); [ -n "$PORT" ] || { kill $S 2>/dev/null || true; echo "FAIL the test shop did not start: $(tail -1 "$W/site.err")"; exit 1; }
printf 'site 127.0.0.1\nprivate 127.0.0.1:%s\n' $PORT > "$W/rules.txt"
( if [ -n "$MODE" ]; then . "$me/tests/umi_env.sh"; fi; exec rexx "$me/bin/host.rex" "$DATA" "$W/spool" "$RULES" 400 $MODE ) > "$W/host.out" 2>&1 & H=$!
trap 'touch "$W/spool/stop"; kill $S 2>/dev/null || true' EXIT
MINE="$REXX_PATH"; MYLIB="${LD_LIBRARY_PATH:-}"
P="$root/packages"
CM="$P/oorexx_cornerman_${CORNERMAN_VERSION:-$(ls "$P" | sed -n 's/^oorexx_cornerman_\(v[0-9.]*-dev[0-9]*\)$/\1/p' | sort -V | tail -1)}"
echo "== core $(basename "$CM")"
# the core that the manifest asks for may not be newer than the core tested here
need=$(sed -n 's/.*"core":">=0\.1-dev\([0-9]*\)".*/\1/p' "$PLUG/cornerman.plugin.json")
[ -n "$need" ] && [ "$need" -le "${CM##*-dev}" ] || { echo "FAIL the manifest needs core dev$need, tested is $CM"; exit 1; }
HOLD="$P/oorexx_slam_sleeperhold_v0.3"
if [ -n "${REXXSQL_LIB:-}" ]; then LIB="$REXXSQL_LIB"; else
  # the headers of the interpreter in use, when they lie beside it
  pre=$(dirname "$(dirname "$(command -v rexx)")")
  if [ -z "${REXX_INCDIR:-}" ] && [ -f "$pre/include/rexx.h" ]; then
    export REXX_INCDIR="$pre/include"
    for l in lib64 lib; do if [ -f "$pre/$l/librexxapi.so" ]; then export REXX_LIBDIR="$pre/$l"; break; fi; done
  fi
  echo "== build librexxsql.so (oorexx_rexxsql_backend_v0.1.1)"
  sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" || exit 1
  LIB="$W/lib"
fi
WIREUI=${WIREUI_SRC:-$P/wire_ui_server_v0.17/src}
EXTRA=${JSON_CLS_DIR:+:$JSON_CLS_DIR}
SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"
# dev38 took a newer Queue Fabric
QF=oorexx_queue_fabric_v0.9-dev6; [ "${CM##*-dev}" -ge 38 ] && QF=oorexx_queue_fabric_v0.9-dev15
SMTPKIT="$SMTP:$SMTP/src:$P/oorexx_socket_provider/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/oorexx_rasenfalcon_auth_roles_v0.1-dev2/src:$P/oorexx_ldap_identity_v0.1-dev9/src:$P/oorexx_secret_broker_v0.2/src:$P/oorexx_ldap_identity_v0.1-dev9:$P/$QF/src"
export RF_SMTP_BRIDGE_DIR="${RF_SMTP_BRIDGE_DIR:-$SMTP/bridge}"
KIT="$P/oorexx_https_server_v0.4.5/rexx:$P/alchemy_secured_dispatch_v0.1-dev6/src:$P/oorexx_access_roles_v0.1-dev3/src:$P/oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning:$P/oorexx_cornerman_provider_gateway_v0.1-dev3:$P/oorexx_access_permissions_v0.2/src:$P/alchemy_objects_v0.8/src:$P/oorexx_work_load_units_v0.12/src:$P/institutional_policy_v0.8/src:$P/security_effect_v0.14/src"
export REXX_PATH="$CM:$CM/tests:$HOLD:$P/oorexx_spreadsheet_intentions/src:$P/oorexx_callback_auth/src:$P/oorexx_crypto_auth/src:$KIT:$WIREUI:$P/oorexx_logging_v0.7/src:$P/oorexx_rexxsql_backend_v0.1.1/src:$P/oorexx_native_database_backends/src:$P/oorexx_crypto_v0.8.5/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$SMTPKIT$EXTRA:$P/oorexx_posix_v0.1-dev1/src:$P/oorexx_posix_v0.1-dev1/src/providers:$P/oorexx_archive_v0.1-dev1/src:$P/oorexx_compress_v0.1-dev5/src:$MINE"
export LD_LIBRARY_PATH="$LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.5/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
BRIDGE="$P/oorexx_crypto_v0.8.5/native/openssl_direct.bridge.json"
cd "$CM"
rexx tests/with_crypto.rex "$mine/tests/$unit.rex" "$W/node" "$HOLD" "$BRIDGE" "$PLUG" "$CM" "http://127.0.0.1:$PORT" "$W/site.log" "$W/spool" "$me/bin" "$mine/plugin/ringside" > "$W/core.out" 2>&1 || true
cat "$W/core.out"
n=$(grep -c -E "^$ids[0-9]+ PASS\$" "$W/core.out" || true)
[ "$n" -eq "$want" ] || { echo "$unit: $n of $want PASS"; exit 1; }
echo "PASS $unit ($want checks) in $(basename "$CM")"
