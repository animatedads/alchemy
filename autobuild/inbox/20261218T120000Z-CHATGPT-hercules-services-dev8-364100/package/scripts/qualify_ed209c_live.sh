#!/usr/bin/env bash
set -euo pipefail

# Full live environment qualification for:
# controller -> sshnode.sh -> ED209C ooRexx -> live Hercules -> resident Rexx
# -> DEVLIST/AWSCMD -> typed Hercules Services -> Logging v0.7 evidence.
#
# This script intentionally cannot PASS from fixture/fake-backend tests.

SELF_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PKG_ROOT=$(cd "$SELF_DIR/.." && pwd)
PKG_ZIP=${HERCULES_PACKAGE_ZIP:-}
SSHNODE=${SSHNODE:-./sshnode.sh}
TARGET=${HERCULES_TEST_HOST:-ed209c}
REMOTE_BASE=${HERCULES_REMOTE_BASE:-/home/azureuser/hercules_services_dev8_live}
HERCULES_HOME=${HERCULES_HOME:-/home/azureuser/mvs-tk5}
HERCULES_LOG=${HERCULES_LOG:-$HERCULES_HOME/log/ed209c-hercules.log}
HERCULES_STDIN=${HERCULES_STDIN:-$HERCULES_HOME/run/hercules.stdin}
REQUEST_DIR=${HERCULES_REQUEST_DIR:-$REMOTE_BASE/run/ED209Z}
RUN_ID=${HERCULES_QUAL_RUN_ID:-ED209C-$(date -u +%Y%m%dT%H%M%SZ)}
EVIDENCE_DIR=${HERCULES_EVIDENCE_DIR:-$PWD/hercules-live-evidence/$RUN_ID}
mkdir -p "$EVIDENCE_DIR"

fail() { printf 'FAIL %s\n' "$*" | tee -a "$EVIDENCE_DIR/summary.txt" >&2; exit 1; }
pass() { printf 'PASS %s\n' "$*" | tee -a "$EVIDENCE_DIR/summary.txt"; }
run_ssh() { "$SSHNODE" "$TARGET" "$@"; }

command -v "$SSHNODE" >/dev/null 2>&1 || [[ -x "$SSHNODE" ]] || fail "sshnode.sh not executable: $SSHNODE"
if [[ -z "$PKG_ZIP" ]]; then
  candidate="$PKG_ROOT/../$(basename "$PKG_ROOT").zip"
  [[ -f "$candidate" ]] && PKG_ZIP="$candidate"
fi
[[ -f "$PKG_ZIP" ]] || fail "set HERCULES_PACKAGE_ZIP to the dev8 zip"

sha256sum "$PKG_ZIP" | tee "$EVIDENCE_DIR/package.sha256"
"$SSHNODE" --transfer "$TARGET" "$PKG_ZIP" /tmp/hercules_services_dev8_live.zip

# Stage package and exact Logging v0.7 reference.  No fake backend is selected.
run_ssh "set -euo pipefail; rm -rf '$REMOTE_BASE/package' '$REMOTE_BASE/logging'; mkdir -p '$REMOTE_BASE/package' '$REMOTE_BASE/logging' '$REQUEST_DIR'; chmod 700 '$REQUEST_DIR'; unzip -oq /tmp/hercules_services_dev8_live.zip -d '$REMOTE_BASE/package'; root=\$(find '$REMOTE_BASE/package' -mindepth 1 -maxdepth 1 -type d | head -1); unzip -oq \"\$root/reference/oorexx_logging_v0.7.zip\" -d '$REMOTE_BASE/logging'; /usr/local/bin/rexx -v 2>&1 | head -3; systemctl is-active tk5-hercules-ed209c.service"
pass "stage and prerequisites"

# Compile/tokenize both host and resident-agent elements with ED209C ooRexx.
run_ssh "set -euo pipefail; root=\$(find '$REMOTE_BASE/package' -mindepth 1 -maxdepth 1 -type d | head -1); logsrc=\$(find '$REMOTE_BASE/logging' -type d -path '*/src' | head -1); export REXX_PATH=\"\$root/src:\$logsrc\"; /usr/local/bin/rexxc \"\$root/src/HerculesServices.cls\" >/dev/null; /usr/local/bin/rexxc \"\$root/src/HerculesManagementCompatibility.cls\" >/dev/null; /usr/local/bin/rexxc \"\$root/src/HerculesMasServiceBridge.cls\" >/dev/null; /usr/local/bin/rexxc \"\$root/agent/HerculesResidentAgent.rex\" >/dev/null"
pass "ooRexx compile/tokenize"

# Clear only this qualification transport.  Dev5 assumed that appending to a
# host file named hercules.stdin injected an HMC command.  The live ED209C run
# disproved that assumption: Hercules never logged the exec command and the
# resident agent never started.  Dev6 uses Hercules' own authenticated HTTP
# syslog command endpoint, which invokes panel_command() inside Hercules.
run_ssh "set -euo pipefail; rm -f '$REQUEST_DIR'/*.req '$REQUEST_DIR'/*.rsp '$REQUEST_DIR'/*.tmp '$REQUEST_DIR'/agent.ready '$REQUEST_DIR'/STOP '$REQUEST_DIR'/agent-native.log"

# Record the real stdin binding for evidence.  It is not treated as a command
# channel unless independently proven.
run_ssh "pid=\$(pgrep -xo hercules || pgrep -f '/hercules .*--NoUI' | head -1); stdin_target=\$(readlink /proc/\$pid/fd/0 2>/dev/null || echo UNKNOWN); echo PID=\$pid; echo STDIN=\$stdin_target" > "$EVIDENCE_DIR/hercules-stdin-binding.txt" 2>&1 || true

HERC_HTTP_URL=${HERCULES_HTTP_URL:-http://127.0.0.1:8038/cgi-bin/api/v1/syslog}
HERC_HTTP_USER=${HERCULES_HTTP_USER:-${TK5_HTTP_USER:-}}
HERC_HTTP_PASSWORD=${HERCULES_HTTP_PASSWORD:-${TK5_HTTP_PASSWORD:-}}

remote_http_cmd() {
  local cmd=$1 outfile=$2 enc auth
  enc=$(python3 -c 'import sys,urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=""))' "$cmd")
  auth=''
  if [[ -n "$HERC_HTTP_USER" || -n "$HERC_HTTP_PASSWORD" ]]; then
    auth="-u '$HERC_HTTP_USER:$HERC_HTTP_PASSWORD'"
  fi
  run_ssh "set -e; curl -fsS $auth '$HERC_HTTP_URL?msgcount=80&command=$enc'" > "$outfile"
}

# Prove the live Hercules command channel and capture integrated Rexx settings.
remote_http_cmd "rexx" "$EVIDENCE_DIR/rexx-state.json" || fail "live Hercules HTTP command channel unavailable or Rexx state probe failed"
remote_http_cmd "shcmdopt" "$EVIDENCE_DIR/shcmdopt-state.json" || true
remote_http_cmd "help exec" "$EVIDENCE_DIR/help-exec.json" || true

root_remote=$(run_ssh "find '$REMOTE_BASE/package' -mindepth 1 -maxdepth 1 -type d | head -1")
launch_cmd="exec $root_remote/agent/HerculesResidentAgent.rex $REQUEST_DIR &&"
printf '%s\n' "$launch_cmd" > "$EVIDENCE_DIR/launch-command.txt"
remote_http_cmd "$launch_cmd" "$EVIDENCE_DIR/launch-response.json" || fail "Hercules rejected resident-agent exec command through HTTP control channel"

ready=0
for _ in $(seq 1 40); do
  if run_ssh "test -s '$REQUEST_DIR/agent.ready'" >/dev/null 2>&1; then ready=1; break; fi
  sleep 0.25
done
if [[ $ready -ne 1 ]]; then
  run_ssh "tail -n 160 '$HERCULES_LOG'" > "$EVIDENCE_DIR/hercules-tail.txt" 2>&1 || true
  remote_http_cmd "rexx list" "$EVIDENCE_DIR/rexx-list-after-launch.json" || true
  fail "live Hercules resident agent did not create ready marker"
fi
run_ssh "cat '$REQUEST_DIR/agent.ready'" | tee "$EVIDENCE_DIR/agent-ready.txt"
pass "resident agent running inside live Hercules"

# Execute the real typed client.  It constructs HerculesLocalBackend +
# HerculesFileAgentTransport and must receive live DEVLIST through AWSCMD.
set +e
run_ssh "set -euo pipefail; root=\$(find '$REMOTE_BASE/package' -mindepth 1 -maxdepth 1 -type d | head -1); logsrc=\$(find '$REMOTE_BASE/logging' -type d -path '*/src' | head -1); export REXX_PATH=\"\$root/src:\$logsrc\"; export HERCULES_SERVICES_INSTANCE=ED209Z HERCULES_SERVICES_HOST=ED209C HERCULES_SERVICES_REQUEST_DIR='$REQUEST_DIR' HERCULES_SERVICES_SYSTEMD_UNIT=tk5-hercules-ed209c.service HERCULES_SERVICES_IPL_DEVICE=0150 HERCULES_QUAL_RUN_ID='$RUN_ID'; cd \"\$root/tests\"; /usr/local/bin/rexx live_hercules_observation.rex '$REQUEST_DIR/host-logging-v07.txt'" > "$EVIDENCE_DIR/live-test.txt" 2>&1
live_rc=$?
set -e

run_ssh "cat '$REQUEST_DIR/host-logging-v07.txt' 2>/dev/null || true" > "$EVIDENCE_DIR/host-logging-v07.txt"
run_ssh "cat '$REQUEST_DIR/agent-native.log' 2>/dev/null || true" > "$EVIDENCE_DIR/agent-native.log"
run_ssh "tail -n 160 '$HERCULES_LOG'" > "$EVIDENCE_DIR/hercules-tail.txt" 2>&1 || true

# Cleanly stop the qualification agent without stopping/restarting Hercules.
run_ssh "touch '$REQUEST_DIR/STOP'" || true
for _ in $(seq 1 40); do
  if ! run_ssh "test -e '$REQUEST_DIR/agent.ready'" >/dev/null 2>&1; then break; fi
  sleep 0.25
done

if [[ $live_rc -ne 0 ]]; then
  cat "$EVIDENCE_DIR/live-test.txt" >&2
  fail "live ED209C -> Hercules -> ED209Z typed observation rc=$live_rc"
fi

grep -q '^PASS LIVE_HERCULES ' "$EVIDENCE_DIR/live-test.txt" || fail "typed live test did not emit PASS"
grep -q 'phase=AGENT_REQUEST_RECEIVED' "$EVIDENCE_DIR/agent-native.log" || fail "agent did not record request receipt"
grep -q 'phase=HERCULES_COMMAND_BEGIN.*command=devlist' "$EVIDENCE_DIR/agent-native.log" || fail "agent did not execute live DEVLIST"
grep -q 'phase=HERCULES_COMMAND_RESULT.*command=devlist.*rc=0' "$EVIDENCE_DIR/agent-native.log" || fail "live DEVLIST did not return rc=0"
grep -Eq 'operation=LIVE_DEVLIST.*phase=COMMIT|phase=COMMIT.*operation=LIVE_DEVLIST' "$EVIDENCE_DIR/host-logging-v07.txt" || fail "Logging v0.7 commit evidence missing"
pass "live typed DEVLIST through Hercules AWSCMD"

printf 'RUN_ID=%s\nEVIDENCE_DIR=%s\n' "$RUN_ID" "$EVIDENCE_DIR" | tee -a "$EVIDENCE_DIR/summary.txt"
printf 'PASS ED209C_LIVE_HERCULES_QUALIFICATION\n' | tee -a "$EVIDENCE_DIR/summary.txt"
