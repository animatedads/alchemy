#!/usr/bin/env bash
# Host-side qualification setup only. No shell, filesystem or native calls in ProviderJob.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
P="${REPO_ROOT:?accepted estate root required}/packages"
CORE="$P/oorexx_memory_fabric_xtp_candidate11/core"
EMU="$P/rexxos_grid_emulator_v0.1-dev17"
XTP="$P/oorexx_xtp_v0.1-dev38"
PLANNER="$P/oorexx_operational_degradation_planner_v0.1-dev5"
REXX_BIN="${REXX_BIN:-$(command -v rexx)}"
OOREXX_INCLUDE="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$REXX_BIN")")")/include}"
for d in "$CORE" "$EMU" "$XTP" "$PLANNER" "$P/alchemy_rto_core_v0.1-dev6" "$P/oorexx_crypto_v0.8.6" "$P/runtime_reference_v0.4" "$P/oorexx_foreign_runtime_v0.22.6" "$P/oorexx_logging_v0.7" "$P/oorexx_queue_fabric_v0.9-dev8" "$P/alchemy_objects_v0.8" "$P/oorexx_storage_fabric_v0.1-dev23" "$P/newshell_llm_v0.1-dev11" "$P/single_time_service_v0.10.1"; do test -d "$d" || { echo "BLOCKED missing $d"; exit 2; }; done
# Pin exact source used for this test, not a moving emulator implementation.
test "$(git hash-object "$EMU/src/GridEmulator.cls")" = e8f1123ba47badc7ed7aab8da432e98d41bedd10
test "$(git hash-object "$EMU/src/GridProcess.cls")" = 992dbe64c929995dc12a3969ad0d599079353fff
test "$(git hash-object "$CORE/src/MemoryFabric.cls")" = 4e713bb6f0d42a987e7d1282040a50278dca44cc
test "$(git hash-object "$CORE/src/MemoryFabricMemoryBlock.cls")" = 53941941aa5abdcaf656bf8436c68c139c806b97
test "$(git hash-object "$CORE/native/memory_block_connector.cpp")" = 788a68a6315f843792555a8e4beaeb164f2cebec
WORK=$(mktemp -d "${TMPDIR:-/tmp}/mf-provider.XXXXXX")
# Logs emitted on failure before deleting private staging. Never print key file.
cleanup() {
  rc=$?
  # Only kill PIDs of the test's own exact script and private work directory.
  for pf in "$WORK"/grid/*.log.pid; do
    [ -f "$pf" ] || continue
    pid=$(cat "$pf")
    [[ "$pid" =~ ^[0-9]+$ ]] || continue
    [ -r "/proc/$pid/cmdline" ] || continue
    if grep -Fqz -- "$HERE/mf-mi.rex" "/proc/$pid/cmdline" && grep -Fqz -- "$WORK/grid" "/proc/$pid/cmdline"; then kill -9 "$pid" 2>/dev/null || true; fi
  done
  if [ "$rc" != 0 ]; then for f in "$WORK"/grid/*.log; do [ -f "$f" ] && { echo "=== $(basename "$f")"; tail -100 "$f"; }; done; fi
  rm -rf "$WORK"
}
trap cleanup EXIT
umask 077
mkdir "$WORK/grid" "$WORK/smoke"
cp -a "$CORE/native" "$WORK/native"
make -C "$WORK/native" clean all OOREXX_INCLUDE="$OOREXX_INCLUDE"
export REXX_PATH="$HERE:$CORE/src:$EMU/src:$EMU/bin:$P/alchemy_rto_core_v0.1-dev6/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src:$P/oorexx_queue_fabric_v0.9-dev8/src:$P/alchemy_objects_v0.8/src:$P/oorexx_storage_fabric_v0.1-dev23/src:$P/newshell_llm_v0.1-dev11/src:$P/single_time_service_v0.10.1/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$WORK/build:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$REXX_BIN" "$HERE/native_replica_smoke.rex" "$WORK/smoke"
cp -a "$PLANNER" "$WORK/planner"; cp -a "$XTP" "$WORK/xtp"
make -C "$WORK/planner" clean all
make -C "$WORK/xtp" clean
make -C "$WORK/xtp" -j2 lib/liboorexx_xtp_native.so bin/xtp-admin OOREXX_INCLUDE="$OOREXX_INCLUDE" OPERATIONAL_PLANNER_DIR="$WORK/planner"
export REXX_PATH="$WORK/xtp/rexx:$REXX_PATH" LD_LIBRARY_PATH="$WORK/xtp/lib:$LD_LIBRARY_PATH"
export XTP_ROUTE_FILE="$WORK/routes.tsv" XTP_HEALTH_FILE="$WORK/health.tsv" MF_KEYS="$WORK/xtp.keys"
# Physical addresses belong solely to host test routing, never the job or logical service contract.
read -r A B < <(python3 -c 'import socket; a=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); b=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); a.bind(("127.0.0.1",0)); b.bind(("127.0.0.1",0)); print(a.getsockname()[1],b.getsockname()[1])')
"$WORK/xtp/bin/xtp-admin" route add MI-MF-LIVE --layer 4 --carrier udp --to "127.0.0.1:$A"
"$WORK/xtp/bin/xtp-admin" route add MI-MF-BACKUP --layer 4 --carrier udp --to "127.0.0.1:$B"
rnd() { head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n'; }
printf 'memory.block.read 0000000000aa0001 encrypt aes256gcm %s\nmemory.block.replica 0000000000aa0002 encrypt aes256gcm %s\n' "$(rnd)" "$(rnd)" > "$MF_KEYS"
export GRID_PKG="$EMU" GRID_REXX="$REXX_BIN" GRID_WORK="$WORK"
cd "$HERE"
"$REXX_BIN" "$HERE/grid_provider_failover.rex" "$WORK/grid" "$HERE/mf-mi.rex" "$REXX_BIN" | tee "$WORK/result.log"
grep -Fx 'PASS MF site and control-relay failure; same job process; direct encrypted XTP payload' "$WORK/result.log"
