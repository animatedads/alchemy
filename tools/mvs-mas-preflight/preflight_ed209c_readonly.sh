#!/usr/bin/env bash
set -euo pipefail
SSHNODE=${SSHNODE:-/home/hc3/alchemy-autobuild/sshnode.sh}
TARGET=${MAS_TEST_HOST:-ed209c}
PREFIX=${MAS_SSH_JOB_ID_PREFIX:-MAS-PREFLIGHT-$(date -u +%Y%m%dT%H%M%SZ)-$$}
HERCULES_LOG=${HERCULES_LOG:-/home/azureuser/mvs-tk5/log/ed209c-hercules.log}
# Reject shell metacharacters in the remote pathname, rather than interpolating them.
[[ $HERCULES_LOG =~ ^/[a-zA-Z0-9_./-]+$ ]] || { echo 'BLOCKED unsafe log path' >&2; exit 2; }
run_gate(){
  local name=$1 command=$2
  local job_id="${PREFIX}-${name}" rc
  printf 'GATE %s job_id=%s\n' "$name" "$job_id"
  if "$SSHNODE" --job-id "$job_id" "$TARGET" "$command"; then
    printf 'PASS %s job_id=%s\n' "$name" "$job_id"
  else
    rc=$?; printf 'BLOCKED %s job_id=%s rc=%s\n' "$name" "$job_id" "$rc" >&2; exit "$rc"
  fi
}
run_gate HERCULES 'systemctl is-active tk5-hercules-ed209c.service'
run_gate LOG_READABLE "test -r '$HERCULES_LOG'"
run_gate S3270 'command -v s3270'
run_gate PORT_3270 "ss -ltn | grep -E '10\\.0\\.0\\.4:3270[[:space:]]'"
run_gate PORT_3505 "ss -ltn | grep -E ':3505[[:space:]]'"
# This is historical evidence only; it is not a live TSO/JES readiness claim.
log_command=$(cat <<'REMOTE'
python3 - '__LOG_PATH__' <<'PY'
import sys
from collections import deque
with open(sys.argv[1], errors='replace') as f:
    lines=deque(f,maxlen=5000)
markers=('TCAS ACCEPTING LOGONS', '$HASP', 'HERC_TCPIP_PROB_STATE')
for marker in markers:
    hits=[x.rstrip() for x in lines if marker in x]
    print(marker, 'observations:', len(hits))
    if not hits: sys.exit(1)
PY
REMOTE
)
run_gate HISTORICAL_LOG_EVIDENCE "${log_command/__LOG_PATH__/$HERCULES_LOG}"
printf 'PASS READONLY_PREFLIGHT_ONLY; live guest readiness and JES execution NOT_RUN\n'
