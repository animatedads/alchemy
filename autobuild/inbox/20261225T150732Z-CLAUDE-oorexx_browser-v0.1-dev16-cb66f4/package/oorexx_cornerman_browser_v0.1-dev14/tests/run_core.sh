#!/bin/sh
# The browser plugin in the real Cornerman core, with the browser host beside it.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026. The core's environment is Cornerman's own.
# sh tests/run_core.sh WORKDIR [try|own]   The newest core in the clone, or CORNERMAN_VERSION=v0.1-devN. With "try" it signs
# plugins.book with Cornerman's own tool and a key made for the test, and reads real web sites (tests/try_signed.rex).
# With "own" (core dev38 or later) the plugin runs in Cornerman's plugin host, a process of its own as in an MI of its own,
# and pages and JavaScript in a µMI: tests/unit_own.rex.
# It   needs ALCHEMY_REPO_ROOT and this package's REXX_PATH (env.sh); REXXSQL_LIB reuses a built librexxsql.so.
set -eu
me=$(cd "$(dirname "$0")/.." && pwd)
W="$1"; unit=unit_core; ids=BC; want=13; RULES="$W/rules.txt"
if [ "${2:-}" = try ]; then unit=try_signed; ids=TS; want=9; RULES="$me/rules/example.rules"; fi
PLUG="$me/plugin"; DATA="$W/node/tc/state/plugins_data"; MODE=""
if [ "${2:-}" = own ]; then unit=unit_own; ids=OB; want=12; PLUG="$me/plugin_own_mi"; DATA="$W/node/host/state/plugins_data"; MODE=umi; fi
rm -rf "$W/node" "$W/spool"; mkdir -p "$W/node" "$W/spool"
root="$ALCHEMY_REPO_ROOT"
SITE=${SITE_PY:-$(ls -d "$me"/../oorexx_web_transport_v*/tests/site.py | tail -1)}
PORT=${TEST_PORT:-18811}; : > "$W/site.log"
python3 "$SITE" $PORT "$W/site.log" > /dev/null 2>&1 & S=$!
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
rexx tests/with_crypto.rex "$me/tests/$unit.rex" "$W/node" "$HOLD" "$BRIDGE" "$PLUG" "$CM" "http://127.0.0.1:$PORT" "$W/site.log" "$W/spool" "$me/bin" > "$W/core.out" 2>&1 || true
cat "$W/core.out"
n=$(grep -c -E "^$ids[0-9]+ PASS\$" "$W/core.out" || true)
[ "$n" -eq "$want" ] || { echo "$unit: $n of $want PASS"; exit 1; }
echo "PASS $unit ($want checks) in $(basename "$CM")"
