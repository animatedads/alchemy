#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
REXX_BIN=${REXX_BIN:-$(command -v rexx || true)}
REXXC_BIN=${REXXC_BIN:-$(command -v rexxc || true)}
[[ -x "$REXX_BIN" && -x "$REXXC_BIN" ]] || { echo 'NOT_RUN rexx and rexxc required' >&2; exit 2; }
work=$(mktemp -d /tmp/hercules-qual.XXXXXXXX)
agent_pid=
cleanup() {
  if [[ -n "$agent_pid" ]]; then kill "$agent_pid" 2>/dev/null || true; wait "$agent_pid" 2>/dev/null || true; fi
  rm -rf "$work"
}
trap cleanup EXIT
unzip -oq "$ROOT/reference/oorexx_logging_v0.7.zip" -d "$work/logging"
unzip -oq "$ROOT/reference/mvs_alchemy_services_v0.1-dev3-pre8-dsfs-durable.zip" -d "$work/mas"
export OOREXX_LOGGING_SRC="$work/logging/oorexx_logging_v0.7/src"
export MAS_PRE8_ROOT="$work/mas/mvs_alchemy_services_v0.1-dev3-pre8-dsfs-durable"
export REXX_PATH="$ROOT/src:$OOREXX_LOGGING_SRC:$MAS_PRE8_ROOT/HOST/src${REXX_PATH:+:$REXX_PATH}"
export HERCULES_TEST_SYSTEMCTL_LOG="$work/systemctl.log"
cd "$ROOT/tests"
for source in ../src/HerculesServices.cls ../src/HerculesManagementCompatibility.cls ../src/HerculesMasServiceBridge.cls ../bin/herculesctl.rex ../agent/HerculesResidentAgent.rex; do
  "$REXXC_BIN" "$source" "$work/compiled.orx" >"$work/compile.log"
done
"$REXX_BIN" hercules_services_test.rex
"$REXX_BIN" multihost_registry_test.rex
"$REXX_BIN" management_compat_test.rex
"$REXX_BIN" mas_service_bridge_test.rex
mkdir "$work/agent"
bash ./fake-agent.sh "$work/agent" &
agent_pid=$!
"$REXX_BIN" production_seams_test.rex "$PWD/fake-systemctl.sh $work/agent"
wait "$agent_pid"
agent_pid=
echo 'PASS fixture qualification; live Hercules qualification remains separate'
