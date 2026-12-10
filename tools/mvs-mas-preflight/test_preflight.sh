#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/sshnode" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
[[ $# = 4 && $1 = --job-id && $3 = ed209c ]]
printf '%s\n' "$2" >> "$CALLS"
if [[ $2 = *HISTORICAL_LOG_EVIDENCE ]]; then
  [[ $4 = *'$HASP'* && $4 = *'TCAS ACCEPTING LOGONS'* && $4 = *'HERC_TCPIP_PROB_STATE'* ]]
fi
if [[ $2 = "test-${FAIL_GATE:-none}" ]]; then exit 17; fi
MOCK
chmod +x "$tmp/sshnode"
export SSHNODE="$tmp/sshnode" CALLS="$tmp/calls" MAS_SSH_JOB_ID_PREFIX=test
unset HASP || true
bash -n "$root/preflight_ed209c_readonly.sh"
bash "$root/preflight_ed209c_readonly.sh" > "$tmp/out"
[[ $(wc -l < "$CALLS") = 6 ]]
grep -Fq 'live guest readiness and JES execution NOT_RUN' "$tmp/out"
for gate in HERCULES LOG_READABLE S3270 PORT_3270 PORT_3505 HISTORICAL_LOG_EVIDENCE; do
  : > "$CALLS"
  rc=0; FAIL_GATE=$gate bash "$root/preflight_ed209c_readonly.sh" > "$tmp/out" 2>&1 || rc=$?
  [[ $rc = 17 && $(tail -1 "$CALLS") = "test-$gate" ]]
  grep -Fq "BLOCKED $gate job_id=test-$gate rc=17" "$tmp/out"
done
: > "$CALLS"
rc=0; HERCULES_LOG="/tmp/a'b" bash "$root/preflight_ed209c_readonly.sh" > "$tmp/out" 2>&1 || rc=$?
[[ $rc = 2 && ! -s $CALLS ]]
echo 'PASS preflight: success, six first-failure cases, unsafe pathname rejection; mock only'
