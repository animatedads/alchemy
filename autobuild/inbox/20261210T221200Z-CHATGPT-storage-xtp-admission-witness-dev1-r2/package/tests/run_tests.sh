#!/usr/bin/env bash
# Host-only scratch setup; pattern reused from accepted MF provider witness.
set -euo pipefail
D=$(cd "$(dirname "$0")/.." && pwd)
P="${REPO_ROOT:?accepted estate checkout required}/packages"
R="${REXX_BIN:-$(command -v rexx)}"
INC="${OOREXX_INCLUDE:-$(dirname "$(dirname "$(readlink -f "$R")")")/include}"
X="$P/oorexx_xtp_v0.1-dev38"
Z="$P/oorexx_memory_fabric_xtp_candidate11/vendor/storage-zoning"
S="$P/oorexx_storage_fabric_v0.1-dev23-precision2/src"
PL="$P/oorexx_operational_degradation_planner_v0.1-dev5"
C="$P/oorexx_crypto_v0.8.6"
F="$P/oorexx_foreign_runtime_v0.22.6"
RT="$P/runtime_reference_v0.4"
for d in "$X" "$Z" "$S" "$PL" "$C" "$F" "$RT"; do test -d "$d" || { echo "BLOCKED missing $d"; exit 2; }; done
test "$(git hash-object "$Z/StorageZoning.cls")" = fa983be109781e1e1a72b6c55ed9ff0fd1d58240
test "$(git hash-object "$S/StorageFabric.cls")" = 89fa740e5f16fab2f93fa3db21fdb0d0ceb34dc9
test "$(git hash-object "$X/rexx/XtpSession.cls")" = 44fab4cf69f311bc3e1d891027f53f928ada234c
test "$(git hash-object "$X/rexx/XtpServiceKeys.cls")" = 7b30e0139a849923c329409c8f0e174fa61ec210
export REXX_PATH="$D/src:$Z:$S:$C/src:$F/rexx:$RT/src${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$F/build:$C/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$R" "$D/tests/test_peer_policy.rex"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/storage-xtp-admit.XXXXXX")
SPID=''
cleanup(){ rc=$?; if [[ -n $SPID ]]; then kill "$SPID" 2>/dev/null || true; wait "$SPID" 2>/dev/null || true; fi; if [[ $rc != 0 && -f "$WORK/server.log" ]]; then cat "$WORK/server.log"; fi; rm -rf "$WORK"; }
trap cleanup EXIT
umask 077
cp -a "$PL" "$WORK/planner"; cp -a "$X" "$WORK/xtp"
make -C "$WORK/planner" clean all
make -C "$WORK/xtp" clean
make -C "$WORK/xtp" -j2 lib/liboorexx_xtp_native.so bin/xtp-admin OOREXX_INCLUDE="$INC" OPERATIONAL_PLANNER_DIR="$WORK/planner"
export REXX_PATH="$WORK/xtp/rexx:$REXX_PATH" LD_LIBRARY_PATH="$WORK/xtp/lib:$LD_LIBRARY_PATH"
export XTP_ROUTE_FILE="$WORK/routes.tsv" XTP_HEALTH_FILE="$WORK/health.tsv"
# Physical address only in scratch host route configuration, not in the job.
PORT="${XTP_STORAGE_TEST_PORT:-46291}"
"$WORK/xtp/bin/xtp-admin" route add ED209F --layer 4 --carrier udp --to "127.0.0.1:$PORT"
"$R" "$D/tests/native_admission.rex" keys "$WORK"
"$R" "$D/tests/native_admission.rex" server "$WORK" > "$WORK/server.log" 2>&1 & SPID=$!
for _ in $(seq 1 400); do [[ -s "$WORK/ready" ]] && break; kill -0 "$SPID" 2>/dev/null || break; sleep .05; done
test -s "$WORK/ready"
"$R" "$D/tests/native_admission.rex" client "$WORK" | tee "$WORK/client.log"
wait "$SPID"; SPID=''
cat "$WORK/server.log"
grep -Fx 'PASS native XTP server: GB release, US refusal, revocation before release' "$WORK/server.log"
grep -Fx 'PASS native XTP client: scoped keys and no downgrade' "$WORK/client.log"
echo 'PASS protected native XTP storage admission witness'
